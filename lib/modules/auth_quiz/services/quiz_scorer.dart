import '../models/quiz_models.dart';

class QuizScore {
  final int correct;
  final int total;
  final double percentage;
  const QuizScore(this.correct, this.total, this.percentage);

  int get incorrect => total - correct;
}

class QuizScorer {
  static QuizScore score(List<QuizQuestion> questions, List<int?> selected) {
    var correct = 0;
    for (var i = 0; i < questions.length; i++) {
      final answer = i < selected.length ? selected[i] : null;
      if (answer != null && answer == questions[i].correctIndex) correct++;
    }
    final total = questions.length;
    final percentage = total == 0 ? 0.0 : correct * 100 / total;
    return QuizScore(correct, total, percentage);
  }
}