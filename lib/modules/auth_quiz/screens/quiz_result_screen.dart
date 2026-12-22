import 'package:flutter/material.dart';

import '../models/quiz_models.dart';
import '../services/quiz_history_repository.dart';
import '../services/quiz_scorer.dart';

class QuizResultScreen extends StatefulWidget {
  const QuizResultScreen({super.key});

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  QuizResultArgs? _args;
  bool _saveStarted = false;

  int get _correct =>
      QuizScorer.score(_args!.questions, _args!.selected).correct;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (_args == null && args is QuizResultArgs) {
      _args = args;
      if (args.saveToHistory && !_saveStarted) {
        _saveStarted = true;
        _saveAttempt();
      }
    }
  }

  Future<void> _saveAttempt() async {
    final a = _args!;
    final total = a.questions.length;
    final correct = _correct;
    try {
      await QuizHistoryRepository().insert(
        QuizAttempt(
          title: a.title.isEmpty ? 'Quiz' : a.title,
          totalQuestions: total,
          correctAnswers: correct,
          percentage: QuizScorer.score(a.questions, a.selected).percentage,
          createdAt: DateTime.now(),
          details: QuizAttempt.encodeDetails(
            a.questions,
            a.selected,
            notes: a.notes,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save this result to history.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = _args;
    if (a == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz Result')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Finish a quiz to see your result here.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final total = a.questions.length;
    final correct = _correct;
    final percent = total == 0 ? 0.0 : correct * 100 / total;
    final message = percent >= 80
        ? 'Excellent work!'
        : percent >= 50
        ? 'Good effort. Review the missed questions below.'
        : 'Keep practicing. Review the answers below.';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          a.saveToHistory
              ? 'Quiz Result'
              : (a.title.isEmpty ? 'Quiz Review' : a.title),
        ),
        automaticallyImplyLeading: !a.saveToHistory,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    '$correct / $total',
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${percent.toStringAsFixed(0)}%',
                    style: const TextStyle(fontSize: 22),
                  ),
                  const SizedBox(height: 8),
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 4),
                  Text('Correct: $correct   Incorrect: ${total - correct}'),
                ],
              ),
            ),
          ),
          // Opened from History: the notes stay folded so the page stays short
          if (!a.saveToHistory && a.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                leading: const Icon(Icons.notes),
                title: const Text('Study notes'),
                shape: const Border(),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.notes),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/quiz-input',
                        (r) => r.settings.name == '/',
                        arguments: {'focusTopic': a.title, 'notes': a.notes},
                      ),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retake with these notes'),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          for (int i = 0; i < total; i++) _reviewCard(a, i),
          if (a.saveToHistory) ...[
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                context,
                '/quiz-input',
                (r) => r.settings.name == '/',
              ),
              child: const Text('New quiz'),
            ),
            if (a.notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              // Opens the quiz form with the same topic and notes filled in
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/quiz-input',
                  (r) => r.settings.name == '/',
                  arguments: {'focusTopic': a.title, 'notes': a.notes},
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('New questions from same notes'),
              ),
            ],
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pushNamed(context, '/quiz-history'),
              child: const Text('View history'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _reviewCard(QuizResultArgs a, int i) {
    final q = a.questions[i];
    final chosen = a.selected[i];
    final isCorrect = chosen == q.correctIndex;
    // Lighter text colours in dark mode so they stay readable
    final dark = Theme.of(context).brightness == Brightness.dark;
    final good = dark ? Colors.green.shade300 : Colors.green.shade900;
    final bad = dark ? Colors.red.shade300 : Colors.red.shade900;
    return Card(
      color: (isCorrect ? Colors.green : Colors.red).withValues(
        alpha: dark ? 0.18 : 0.08,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${i + 1}. ${q.question}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              'Your answer: ${chosen == null ? 'Not answered' : q.options[chosen]}',
              style: TextStyle(color: isCorrect ? good : bad),
            ),
            if (!isCorrect)
              Text(
                'Correct answer: ${q.options[q.correctIndex]}',
                style: TextStyle(color: good),
              ),
          ],
        ),
      ),
    );
  }
}
