import 'package:flutter/material.dart';
import '../services/summary_repository.dart';

class SavedSummariesScreen extends StatefulWidget {
  const SavedSummariesScreen({super.key});

  @override
  State<SavedSummariesScreen> createState() => _SavedSummariesScreenState();
}

class _SavedSummariesScreenState extends State<SavedSummariesScreen> {
  final _repo = SummaryRepository();
  List<SavedSummary> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // SQLite se saari summaries lao (nayi sab se upar)
  Future<void> _load() async {
    try {
      final items = await _repo.getAll();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load your summaries.';
        _loading = false;
      });
    }
  }

  Future<void> _delete(SavedSummary s) async {
    // 1. Pehle user se poochho
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete summary'),
        content: Text('Delete "${s.title}"? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true) return;

    try {
      // 2. SQLite se us id wali row delete karo
      final count = await _repo.delete(s.id);
      // 3. Database se list dobara lao, taake screen par wahi dikhe jo database mein hai
      await _load();
      // 4. Result batao
      _showMessage(count == 1 ? 'Summary deleted' : 'Summary was not found');
    } catch (e) {
      _showMessage('Could not delete summary.');
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _date(DateTime d) =>
      '${d.day}/${d.month}/${d.year}  ${d.hour}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved Summaries')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(child: Text(_error!));
    }
    if (_items.isEmpty) {
      return const Center(child: Text('No saved summaries yet.'));
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Text('Tap a summary to read it.'),
        ),
        for (final s in _items)
          Card(
            // har card ki apni id, taake delete ke baad cards mix na hon
            key: ValueKey(s.id),
            child: ExpansionTile(
              title: Text(s.title),
              subtitle: Text(_date(s.createdAt)),
              shape: const Border(),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              children: [
                Text(s.summary),
                const SizedBox(height: 12),
                Text('Key Points',
                    style: Theme.of(context).textTheme.titleSmall),
                for (final p in s.keyPoints)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('• $p'),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _delete(s),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
