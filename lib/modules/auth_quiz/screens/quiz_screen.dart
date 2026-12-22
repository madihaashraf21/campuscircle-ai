import 'package:flutter/material.dart';

import '../models/quiz_models.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  QuizSession? _session;
  List<int?> _selected = [];
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (_session == null && args is QuizSession) {
      _session = args;
      _selected = List<int?>.filled(args.questions.length, null);
    }
  }

  // Asks before leaving, so answers are not lost by pressing back by mistake
  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave quiz?'),
        content: const Text('Your answers will not be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  Future<void> _submit() async {
    final session = _session!;
    final unanswered = _selected.where((s) => s == null).length;
    if (unanswered > 0) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Submit quiz?'),
          content: Text('You have $unanswered unanswered question(s).'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep answering'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit'),
            ),
          ],
        ),
      );
      if (yes != true) return;
    }
    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      '/quiz-result',
      arguments: QuizResultArgs(
        title: session.title,
        questions: session.questions,
        selected: List<int?>.from(_selected),
        notes: session.notes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Open the quiz from AI Quiz Input to generate questions first.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final total = session.questions.length;
    final q = session.questions[_index];
    final isLast = _index == total - 1;

    final answered = _selected.any((s) => s != null);

    return PopScope(
      canPop: !answered,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(session.title.isEmpty ? 'Quiz' : session.title),
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(value: (_index + 1) / total),
              const SizedBox(height: 8),
              Text('Question ${_index + 1} of $total'),
              const SizedBox(height: 16),
              Text(
                q.question,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: [
                    for (int i = 0; i < q.options.length; i++)
                      Card(
                        color: _selected[_index] == i
                            ? Theme.of(context).colorScheme.primaryContainer
                            : null,
                        child: ListTile(
                          leading: Icon(
                            _selected[_index] == i
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                          ),
                          title: Text(q.options[i]),
                          onTap: () => setState(() => _selected[_index] = i),
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _index == 0
                          ? null
                          : () => setState(() => _index--),
                      child: const Text('Previous'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: isLast
                          ? _submit
                          : () => setState(() => _index++),
                      child: Text(isLast ? 'Submit' : 'Next'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
