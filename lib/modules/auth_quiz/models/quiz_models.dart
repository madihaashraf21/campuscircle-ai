import 'dart:convert';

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
    final options = (json['options'] as List).map((e) => e.toString()).toList();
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

  Map<String, dynamic> toJson() => {
    'question': question,
    'options': options,
    'correctIndex': correctIndex,
  };
}

class QuizSession {
  final String title;
  final List<QuizQuestion> questions;
  // The notes the quiz was made from, so a new quiz can use them again
  final String notes;
  const QuizSession({
    required this.title,
    required this.questions,
    this.notes = '',
  });
}

class QuizResultArgs {
  final String title;
  final List<QuizQuestion> questions;
  final List<int?> selected;
  final bool saveToHistory;
  final String notes;
  const QuizResultArgs({
    required this.title,
    required this.questions,
    required this.selected,
    this.saveToHistory = true,
    this.notes = '',
  });
}

class QuizAttempt {
  final int? id;
  final String title;
  final int totalQuestions;
  final int correctAnswers;
  final double percentage;
  final DateTime createdAt;
  final String? details;

  const QuizAttempt({
    this.id,
    required this.title,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.percentage,
    required this.createdAt,
    this.details,
  });

  static String encodeDetails(
    List<QuizQuestion> questions,
    List<int?> selected, {
    String notes = '',
  }) {
    return jsonEncode({
      'questions': questions.map((q) => q.toJson()).toList(),
      'selected': selected,
      'notes': notes,
    });
  }

  // The study notes this quiz was made from ('' for older attempts)
  String get notes {
    final raw = details;
    if (raw == null || raw.isEmpty) return '';
    try {
      return ((jsonDecode(raw) as Map)['notes'] ?? '').toString();
    } catch (_) {
      return '';
    }
  }

  QuizResultArgs? toReviewArgs() {
    final raw = details;
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final questions = (json['questions'] as List)
          .map((q) => QuizQuestion.fromJson(q as Map<String, dynamic>))
          .toList();
      final selected = (json['selected'] as List)
          .map((e) => e as int?)
          .toList();
      return QuizResultArgs(
        title: title,
        questions: questions,
        selected: selected,
        saveToHistory: false,
        notes: notes,
      );
    } catch (_) {
      return null;
    }
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'title': title,
    'total_questions': totalQuestions,
    'correct_answers': correctAnswers,
    'percentage': percentage,
    'created_at': createdAt.toIso8601String(),
    'details': details,
  };

  factory QuizAttempt.fromMap(Map<String, Object?> map) => QuizAttempt(
    id: map['id'] as int?,
    title: map['title'] as String,
    totalQuestions: map['total_questions'] as int,
    correctAnswers: map['correct_answers'] as int,
    percentage: (map['percentage'] as num).toDouble(),
    createdAt: DateTime.parse(map['created_at'] as String),
    details: map['details'] as String?,
  );
}
