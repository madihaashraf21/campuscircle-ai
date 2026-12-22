import 'package:flutter/material.dart';
import '../services/gemini_service.dart';
import '../services/summary_repository.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  final _gemini = GeminiService();
  Future<SummaryResult>? _future;
  String _title = 'Summary';
  String _notes = '';
  bool _saved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_future != null) return;
    final args = ModalRoute.of(context)?.settings.arguments as Map?;
    _title = (args?['title'] as String?) ?? 'Summary';
    _notes = (args?['notes'] as String?) ?? '';
    // The input screen already made the summary, so show it straight away
    final ready = args?['result'];
    _future = ready is SummaryResult
        ? Future.value(ready)
        : _gemini.summarize(_notes);
  }

  void _retry() {
    setState(() => _future = _gemini.summarize(_notes));
  }

  Future<void> _save(SummaryResult result) async {
    try {
      await SummaryRepository().save(title: _title, result: result);
      setState(() => _saved = true);
      _showMessage('Summary saved');
    } catch (e) {
      _showMessage('Could not save summary: $e');
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Summary')),
      body: FutureBuilder<SummaryResult>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      snapshot.error.toString().replaceFirst('Exception: ', ''),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _retry,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final result = snapshot.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(result.summary),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Key Points',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                ...result.keyPoints.map(
                  (p) => ListTile(
                    leading: const Icon(Icons.check_circle_outline),
                    title: Text(p),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _saved ? null : () => _save(result),
                    icon: Icon(_saved ? Icons.check : Icons.save_alt),
                    label: Text(_saved ? 'Saved' : 'Save summary'),
                  ),
                ),
                const SizedBox(height: 12),
                // Opens AI Quiz with the same notes already filled in
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pushNamed(
                      context,
                      '/quiz-input',
                      arguments: {'focusTopic': _title, 'notes': _notes},
                    ),
                    icon: const Icon(Icons.quiz_outlined),
                    label: const Text('Make a quiz from these notes'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
