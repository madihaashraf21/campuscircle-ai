import 'package:flutter/material.dart';
import '../../core/models/resource.dart';
import '../../core/repositories/sqlite_resource_repository.dart';

class SavedResourcesScreen extends StatefulWidget {
  const SavedResourcesScreen({super.key});

  @override
  State<SavedResourcesScreen> createState() => _SavedResourcesScreenState();
}

class _SavedResourcesScreenState extends State<SavedResourcesScreen> {
  final SqliteResourceRepository _repository = SqliteResourceRepository();
  List<Resource> _savedResources = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    setState(() => _isLoading = true);
    final items = await _repository.getBookmarked();
    if (mounted) {
      setState(() {
        _savedResources = items;
        _isLoading = false;
      });
    }
  }

  Future<void> _removeBookmark(Resource resource) async {
    if (resource.id == null) return;
    await _repository.setBookmark(resource.id!, false);
    await _loadSaved();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Removed from Saved Resources'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Resources'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _savedResources.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.bookmark_border,
                        size: 64,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No saved resources yet',
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap the bookmark icon on any resource to save it here',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _savedResources.length,
                  itemBuilder: (context, index) {
                    final item = _savedResources[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.bookmark),
                        ),
                        title: Text(
                          item.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${item.subject} • Semester ${item.semester} • ${item.category}',
                        ),
                        trailing: IconButton(
                          tooltip: 'Remove Bookmark',
                          icon: const Icon(Icons.bookmark_remove_outlined),
                          onPressed: () => _removeBookmark(item),
                        ),
                        onTap: () async {
                          await Navigator.pushNamed(
                            context,
                            '/resource-details',
                            arguments: item,
                          );
                          _loadSaved();
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
