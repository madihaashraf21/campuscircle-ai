import 'package:flutter/material.dart';
import 'models/resource.dart';
import 'repositories/sqlite_resource_repository.dart';

class DbTestScreen extends StatefulWidget {
  const DbTestScreen({super.key});

  @override
  State<DbTestScreen> createState() => _DbTestScreenState();
}

class _DbTestScreenState extends State<DbTestScreen> {
  final _repo = SqliteResourceRepository();
  final _search = TextEditingController();
  List<Resource> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final items = await _repo.search(query: _search.text);
    if (!mounted) return;
    setState(() => _items = items);
  }

  Future<void> _addSample() async {
    await _repo.insert(Resource(
      title: 'Sample notes ${_items.length + 1}',
      subject: 'Mobile Computing',
      semester: 5,
      category: _items.length.isEven ? 'Notes' : 'Past Paper',
      description: 'Test resource',
      createdAt: DateTime.now(),
    ));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DB test (temporary)')),
      floatingActionButton: FloatingActionButton(
        onPressed: _addSample,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(
                  labelText: 'Search', border: OutlineInputBorder()),
              onChanged: (_) => _load(),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                for (final r in _items)
                  ListTile(
                    title: Text(r.title),
                    subtitle: Text(
                        '${r.subject} - Sem ${r.semester} - ${r.category}'),
                    leading: IconButton(
                      icon: Icon(r.isBookmarked
                          ? Icons.bookmark
                          : Icons.bookmark_border),
                      onPressed: () async {
                        await _repo.setBookmark(r.id!, !r.isBookmarked);
                        _load();
                      },
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () async {
                        await _repo.delete(r.id!);
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}