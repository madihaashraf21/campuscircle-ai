import 'package:flutter/material.dart';
import '../services/gemini_service.dart';

class SummaryInputScreen extends StatefulWidget {
  const SummaryInputScreen({super.key});

  @override
  State<SummaryInputScreen> createState() => _SummaryInputScreenState();
}

class _SummaryInputScreenState extends State<SummaryInputScreen> {
  static const int _minNotesLength = 50;
  static const int _maxNotesLength = 12000;

  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  final _gemini = GeminiService();
  bool _loading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _generate() async {
    final notes = _notesController.text.trim();
    if (notes.isEmpty) {
      _showMessage('Please paste some notes first');
      return;
    }
    if (notes.length < _minNotesLength) {
      _showMessage(
        'Notes are too short. Please add at least $_minNotesLength characters.',
      );
      return;
    }
    final title = _titleController.text.trim();
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final result = await _gemini.summarize(notes);
      if (!mounted) return;
      Navigator.pushNamed(
        context,
        '/summary',
        arguments: {
          'title': title.isEmpty ? 'Untitled notes' : title,
          'notes': notes,
          'result': result,
        },
      );
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final length = _notesController.text.trim().length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Notes Summary'),
        actions: [
          IconButton(
            tooltip: 'Saved summaries',
            icon: const Icon(Icons.save_alt),
            onPressed: _loading
                ? null
                : () => Navigator.pushNamed(context, '/saved-summaries'),
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Paste your study notes and Gemini will summarize them.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _titleController,
                  enabled: !_loading,
                  decoration: const InputDecoration(
                    labelText: 'Title (for example: Flutter Widgets)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _notesController,
                  enabled: !_loading,
                  maxLines: 10,
                  maxLength: _maxNotesLength,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Paste your notes here',
                    alignLabelWithHint: true,
                    border: const OutlineInputBorder(),
                    helperText: length < _minNotesLength
                        ? 'At least $_minNotesLength characters ($length so far)'
                        : null,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _loading ? null : _generate,
                    icon: const Icon(Icons.notes),
                    label: const Text('Generate summary'),
                  ),
                ),
              ],
            ),
          ),

          if (_loading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.25),
                alignment: Alignment.center,
                child: const Card(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 28, vertical: 22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Generating summary...'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
