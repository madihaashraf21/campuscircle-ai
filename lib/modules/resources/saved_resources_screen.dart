import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/models/resource.dart';
import '../../core/repositories/sqlite_resource_repository.dart';

class SavedResourcesScreen extends StatefulWidget {
  const SavedResourcesScreen({super.key});

  @override
  State<SavedResourcesScreen> createState() => _SavedResourcesScreenState();
}

class _SavedResourcesScreenState extends State<SavedResourcesScreen> {
  final SqliteResourceRepository _localRepo = SqliteResourceRepository();
  List<Resource> _savedResources = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    setState(() => _isLoading = true);
    try {
      final items = await _localRepo.getBookmarked();
      if (!mounted) return;
      setState(() => _savedResources = items);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load saved resources: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _removeBookmark(Resource item) async {
    if (item.id == null) return;
    try {
      await _localRepo.delete(item.id!);
      await _loadSaved();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Removed from Saved Resources')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to remove bookmark: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved Resources (Offline)')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _savedResources.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bookmark_border,
                      size: 56,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No saved resources yet',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap the bookmark icon on any campus note or past paper to save it offline on your phone.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _savedResources.length,
              itemBuilder: (context, index) {
                final item = _savedResources[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: Colors.teal.withValues(alpha: 0.12),
                      child: const Icon(Icons.bookmark, color: Colors.teal),
                    ),
                    title: Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${item.subject} • Sem ${item.semester} • ${item.category}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    trailing: IconButton(
                      tooltip: 'Remove Bookmark',
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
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
