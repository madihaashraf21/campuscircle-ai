import 'package:flutter/material.dart';

class SummaryInputScreen extends StatefulWidget {
  const SummaryInputScreen({super.key});

  @override
  State<SummaryInputScreen> createState() => _SummaryInputScreenState();
}

class _SummaryInputScreenState extends State<SummaryInputScreen> {
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

    void _generate() {
    final notes = _notesController.text.trim();
    if (notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please paste some notes first')),
      );
      return;
    }
    final title = _titleController.text.trim();
    Navigator.pushNamed(
      context,
      '/summary',
      arguments: {
        'title': title.isEmpty ? 'Untitled notes' : title,
        'notes': notes,
      },
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Notes Summary'),
        actions: [
          IconButton(
            tooltip: 'Saved summaries',
            icon: const Icon(Icons.save_alt),
            onPressed: () => Navigator.pushNamed(context, '/saved-summaries'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
                'Paste your study notes and Gemini will summarize them.'),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title (for example: Flutter Widgets)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              maxLines: 10,
              decoration: const InputDecoration(
                labelText: 'Paste your notes here',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: _generate,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Generate summary'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}