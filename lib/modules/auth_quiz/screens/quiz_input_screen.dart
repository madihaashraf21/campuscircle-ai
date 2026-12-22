import 'package:flutter/material.dart';

import '../models/quiz_models.dart';
import '../services/gemini_service.dart';

class QuizInputScreen extends StatefulWidget {
  const QuizInputScreen({super.key});

  @override
  State<QuizInputScreen> createState() => _QuizInputScreenState();
}

class _QuizInputScreenState extends State<QuizInputScreen> {
  final _formKey = GlobalKey<FormState>();
  final _topic = TextEditingController();
  final _notes = TextEditingController();
  final _service = GeminiService();
  int _count = 5;
  bool _loading = false;
  bool _filledFromArgs = false;

  // Other screens can open this one with a topic and/or notes already filled in,
  // e.g. {'focusTopic': 'Linked Lists'} from the weak-topic card on Home.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filledFromArgs) return;
    _filledFromArgs = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map) {
      final topic = args['focusTopic'];
      final notes = args['notes'];
      if (topic is String) _topic.text = topic;
      if (notes is String) _notes.text = notes;
    }
  }

  @override
  void dispose() {
    _topic.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _show(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _generate() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final questions = await _service.generateQuiz(
        _notes.text.trim(),
        count: _count,
      );
      if (!mounted) return;
      Navigator.pushNamed(
        context,
        '/quiz',
        arguments: QuizSession(
          title: _topic.text.trim(),
          questions: questions,
          notes: _notes.text.trim(),
        ),
      );
    } on GeminiException catch (e) {
      _show(e.message);
    } catch (_) {
      _show('Could not generate the quiz. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Quiz'),
        actions: [
          IconButton(
            tooltip: 'Quiz history',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.pushNamed(context, '/quiz-history'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste your study notes and Gemini will create a quiz from them.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _topic,
                decoration: const InputDecoration(
                  labelText: 'Topic (for example: Flutter Widgets)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter a topic name'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notes,
                maxLines: 10,
                decoration: const InputDecoration(
                  labelText: 'Study notes',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'Paste your study notes';
                  if (value.length < 50) {
                    return 'Add at least 50 characters so the quiz has enough content';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                initialValue: _count,
                decoration: const InputDecoration(
                  labelText: 'Number of questions',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 5, child: Text('5 questions')),
                  DropdownMenuItem(value: 10, child: Text('10 questions')),
                ],
                onChanged: (v) => setState(() => _count = v ?? 5),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: _loading ? null : _generate,
                  icon: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.play_arrow),
                  label: Text(_loading ? 'Generating...' : 'Generate quiz'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
