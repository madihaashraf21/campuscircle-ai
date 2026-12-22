import 'package:flutter/material.dart';

import '../../../core/widgets/fade_slide_in.dart';
import '../models/quiz_models.dart';
import '../services/quiz_history_repository.dart';

class QuizHistoryScreen extends StatefulWidget {
  const QuizHistoryScreen({super.key});

  @override
  State<QuizHistoryScreen> createState() => _QuizHistoryScreenState();
}

class _QuizHistoryScreenState extends State<QuizHistoryScreen> {
  final _repo = QuizHistoryRepository();
  late Future<List<QuizAttempt>> _future;
  String? _topic; // null means all topics
  // Swiped away, hidden at once while the delete runs
  final Set<int> _hidden = {};

  Future<void> _delete(QuizAttempt attempt) async {
    setState(() => _hidden.add(attempt.id!));
    await _repo.delete(attempt.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Quiz deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            await _repo.insert(attempt); // same id, so it goes back in place
            _hidden.remove(attempt.id);
            _reload();
          },
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _future = _repo.getAll();
  }

  void _reload() => setState(() => _future = _repo.getAll());

  Future<void> _clear() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear history'),
        content: const Text('Delete all quiz attempts? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await _repo.clear();
      _reload();
    }
  }

  void _open(QuizAttempt attempt) {
    final args = attempt.toReviewArgs();
    if (args == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No details were saved for this attempt.'),
        ),
      );
      return;
    }
    Navigator.pushNamed(context, '/quiz-result', arguments: args);
  }

  // Green for good, orange for okay, red for weak
  Color _scoreColor(double percentage) {
    if (percentage >= 75) return Colors.green;
    if (percentage >= 50) return Colors.orange;
    return Colors.red;
  }

  String _date(DateTime d) =>
      '${d.day}/${d.month}/${d.year}  ${d.hour}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz History'),
        actions: [
          IconButton(
            tooltip: 'Clear history',
            icon: const Icon(Icons.delete_outline),
            onPressed: _clear,
          ),
        ],
      ),
      body: FutureBuilder<List<QuizAttempt>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load your history.'));
          }
          final all = (snapshot.data ?? [])
              .where((a) => !_hidden.contains(a.id))
              .toList();
          // Topic names, written the same way only once
          final topics = <String>{
            for (final a in all)
              if (a.title.trim().isNotEmpty) a.title.trim(),
          }.toList()..sort();
          final items = _topic == null
              ? all
              : all
                    .where(
                      (a) =>
                          a.title.trim().toLowerCase() == _topic!.toLowerCase(),
                    )
                    .toList();
          if (all.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.quiz_outlined,
                    size: 56,
                    color: Theme.of(context).disabledColor,
                  ),
                  const SizedBox(height: 8),
                  const Text('No quizzes attempted yet.'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () async {
                      await Navigator.pushNamed(context, '/quiz-input');
                      _reload();
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Start a quiz'),
                  ),
                ],
              ),
            );
          }
          final average =
              items.map((e) => e.percentage).reduce((a, b) => a + b) /
              items.length;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          _CountUp(
                            value: items.length,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text('Attempts'),
                        ],
                      ),
                      Column(
                        children: [
                          _CountUp(
                            value: average.round(),
                            suffix: '%',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text('Average score'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (topics.length > 1) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: _topic,
                  decoration: const InputDecoration(labelText: 'Topic'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('All topics'),
                    ),
                    for (final t in topics)
                      DropdownMenuItem(value: t, child: Text(t)),
                  ],
                  onChanged: (v) => setState(() => _topic = v),
                ),
              ],
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Text('Tap an attempt to review it. Swipe it to delete.'),
              ),
              for (final (i, a) in items.indexed)
                FadeSlideIn(
                  key: ValueKey(a.id),
                  index: i,
                  child: Dismissible(
                    key: ValueKey('attempt-${a.id}'),
                    onDismissed: (_) => _delete(a),
                    background: Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    secondaryBackground: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    child: Card(
                      child: ListTile(
                        onTap: () => _open(a),
                        title: Text(a.title),
                        subtitle: Text(_date(a.createdAt)),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${a.correctAnswers}/${a.totalQuestions}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${a.percentage.toStringAsFixed(0)}%',
                              style: TextStyle(
                                color: _scoreColor(a.percentage),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// A number that counts up from 0 when the screen opens
class _CountUp extends StatelessWidget {
  final int value;
  final String suffix;
  final TextStyle? style;

  const _CountUp({required this.value, this.suffix = '', this.style});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: value),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('$v$suffix', style: style),
    );
  }
}
