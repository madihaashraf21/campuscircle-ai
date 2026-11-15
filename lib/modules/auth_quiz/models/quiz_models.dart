class QuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;

  const QuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final options =
        (json['options'] as List).map((e) => e.toString()).toList();
    final correct = json['correctIndex'];
    if (options.length < 2 ||
        correct is! int ||
        correct < 0 ||
        correct >= options.length) {
      throw const FormatException('Invalid question');
    }
    return QuizQuestion(
      question: json['question'].toString(),
      options: options,
      correctIndex: correct,
    );
  }
}

class QuizSession {
  final String title;
  final List<QuizQuestion> questions;
  const QuizSession({required this.title, required this.questions});
}

class QuizResultArgs {
  final String title;
  final List<QuizQuestion> questions;
  final List<int?> selected;
  const QuizResultArgs({
    required this.title,
    required this.questions,
    required this.selected,
  });
}

class QuizAttempt {
  final int? id;
  final String title;
  final int totalQuestions;
  final int correctAnswers;
  final double percentage;
  final DateTime createdAt;

  const QuizAttempt({
    this.id,
    required this.title,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.percentage,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'total_questions': totalQuestions,
        'correct_answers': correctAnswers,
        'percentage': percentage,
        'created_at': createdAt.toIso8601String(),
      };

  factory QuizAttempt.fromMap(Map<String, Object?> map) => QuizAttempt(
        id: map['id'] as int?,
        title: map['title'] as String,
        totalQuestions: map['total_questions'] as int,
        correctAnswers: map['correct_answers'] as int,
        percentage: (map['percentage'] as num).toDouble(),
        createdAt: DateTime.parse(map['created_at'] as String),
      );
}