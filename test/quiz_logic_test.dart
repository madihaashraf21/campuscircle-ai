import 'package:campuscircle_ai/modules/auth_quiz/models/quiz_models.dart';
import 'package:campuscircle_ai/modules/auth_quiz/services/quiz_scorer.dart';
import 'package:flutter_test/flutter_test.dart';

QuizQuestion question(int correctIndex) => QuizQuestion(
      question: 'Sample question',
      options: const ['A', 'B', 'C', 'D'],
      correctIndex: correctIndex,
    );

void main() {
  group('QuizScorer', () {
    final questions = [question(0), question(1), question(2), question(3)];

    test('all correct gives 100 percent', () {
      final s = QuizScorer.score(questions, [0, 1, 2, 3]);
      expect(s.correct, 4);
      expect(s.total, 4);
      expect(s.percentage, 100);
      expect(s.incorrect, 0);
    });

    test('all wrong gives 0 percent', () {
      final s = QuizScorer.score(questions, [3, 2, 1, 0]);
      expect(s.correct, 0);
      expect(s.percentage, 0);
      expect(s.incorrect, 4);
    });

    test('unanswered questions count as incorrect', () {
      final s = QuizScorer.score(questions, [0, null, null, 3]);
      expect(s.correct, 2);
      expect(s.incorrect, 2);
      expect(s.percentage, 50);
    });

    test('mixed answers give the right percentage', () {
      final five = [question(0), question(1), question(2), question(3), question(0)];
      final s = QuizScorer.score(five, [0, 1, 2, 0, 1]);
      expect(s.correct, 3);
      expect(s.percentage, 60);
    });

    test('empty quiz gives zero and does not divide by zero', () {
      final s = QuizScorer.score([], []);
      expect(s.correct, 0);
      expect(s.total, 0);
      expect(s.percentage, 0);
    });

    test('missing answers at the end count as unanswered', () {
      final s = QuizScorer.score(questions, [0, 1]);
      expect(s.correct, 2);
      expect(s.percentage, 50);
    });
  });

  group('QuizQuestion.fromJson', () {
    test('parses a valid question', () {
      final q = QuizQuestion.fromJson({
        'question': 'What is Flutter?',
        'options': ['A UI toolkit', 'A database', 'An OS', 'A browser'],
        'correctIndex': 0,
      });
      expect(q.question, 'What is Flutter?');
      expect(q.options.length, 4);
      expect(q.correctIndex, 0);
    });

    test('rejects a correctIndex outside the options', () {
      expect(
        () => QuizQuestion.fromJson({
          'question': 'Q',
          'options': ['A', 'B', 'C', 'D'],
          'correctIndex': 4,
        }),
        throwsFormatException,
      );
    });

    test('rejects a negative correctIndex', () {
      expect(
        () => QuizQuestion.fromJson({
          'question': 'Q',
          'options': ['A', 'B', 'C', 'D'],
          'correctIndex': -1,
        }),
        throwsFormatException,
      );
    });

    test('rejects fewer than two options', () {
      expect(
        () => QuizQuestion.fromJson({
          'question': 'Q',
          'options': ['Only one'],
          'correctIndex': 0,
        }),
        throwsFormatException,
      );
    });

    test('rejects a missing correctIndex', () {
      expect(
        () => QuizQuestion.fromJson({
          'question': 'Q',
          'options': ['A', 'B'],
        }),
        throwsFormatException,
      );
    });
  });

  group('QuizAttempt', () {
    final questions = [question(1), question(2)];

    test('details can be encoded and decoded for review', () {
      final attempt = QuizAttempt(
        title: 'Flutter basics',
        totalQuestions: 2,
        correctAnswers: 1,
        percentage: 50,
        createdAt: DateTime(2026, 11, 15, 10, 30),
        details: QuizAttempt.encodeDetails(questions, [1, null]),
      );

      final review = attempt.toReviewArgs();
      expect(review, isNotNull);
      expect(review!.questions.length, 2);
      expect(review.selected, [1, null]);
      expect(review.title, 'Flutter basics');
      expect(review.saveToHistory, false);
    });

    test('review is null when no details were saved', () {
      final attempt = QuizAttempt(
        title: 'Old attempt',
        totalQuestions: 2,
        correctAnswers: 1,
        percentage: 50,
        createdAt: DateTime(2026, 11, 15),
      );
      expect(attempt.toReviewArgs(), isNull);
    });

    test('review is null when the details are damaged', () {
      final attempt = QuizAttempt(
        title: 'Broken',
        totalQuestions: 1,
        correctAnswers: 0,
        percentage: 0,
        createdAt: DateTime(2026, 11, 15),
        details: 'not valid json',
      );
      expect(attempt.toReviewArgs(), isNull);
    });

    test('toMap and fromMap keep every field', () {
      final original = QuizAttempt(
        id: 7,
        title: 'Round trip',
        totalQuestions: 5,
        correctAnswers: 4,
        percentage: 80,
        createdAt: DateTime(2026, 11, 15, 9, 45),
        details: 'x',
      );
      final copy = QuizAttempt.fromMap(original.toMap());
      expect(copy.id, 7);
      expect(copy.title, 'Round trip');
      expect(copy.totalQuestions, 5);
      expect(copy.correctAnswers, 4);
      expect(copy.percentage, 80);
      expect(copy.createdAt, DateTime(2026, 11, 15, 9, 45));
      expect(copy.details, 'x');
    });
  });
}