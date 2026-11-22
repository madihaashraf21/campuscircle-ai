import 'package:flutter/material.dart';
import '../services/gemini_service.dart';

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_future != null) return;
    final args = ModalRoute.of(context)?.settings.arguments
        as Map<String, String>?;
    _title = args?['title'] ?? 'Summary';
    _notes = args?['notes'] ?? '';
    _future = _gemini.summarize(_notes);
  }

  void _retry() {
    setState(() => _future = _gemini.summarize(_notes));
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
                    Text('Could not generate summary:\n${snapshot.error}',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                        onPressed: _retry, child: const Text('Try again')),
                  ],
                ),
              ),
            );
          }

          final result = snapshot.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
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
                Text('Key Points',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                ...result.keyPoints.map(
                  (p) => ListTile(
                    leading: const Icon(Icons.check_circle_outline),
                    title: Text(p),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Saving comes in the next step')),
                  ),
                  child: const Text('Save Summary'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}