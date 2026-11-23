import 'package:flutter/material.dart';
import '../../core/models/resource.dart';
import '../../core/repositories/sqlite_resource_repository.dart';

class ResourceDetailsScreen extends StatefulWidget {
  const ResourceDetailsScreen({super.key});

  @override
  State<ResourceDetailsScreen> createState() => _ResourceDetailsScreenState();
}

class _ResourceDetailsScreenState extends State<ResourceDetailsScreen> {
  final SqliteResourceRepository _repository = SqliteResourceRepository();
  Resource? _resource;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resource == null) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Resource) {
        _resource = args;
      }
    }
  }

  Future<void> _toggleBookmark() async {
    if (_resource == null || _resource!.id == null) return;
    final newValue = !_resource!.isBookmarked;
    await _repository.setBookmark(_resource!.id!, newValue);
    setState(() {
      _resource = _resource!.copyWith(isBookmarked: newValue);
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newValue ? 'Bookmarked!' : 'Removed from bookmarks',
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _confirmDelete() async {
    if (_resource == null || _resource!.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Resource'),
        content: Text(
          'Are you sure you want to delete "${_resource!.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _repository.delete(_resource!.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resource deleted')),
        );
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_resource == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Resource Details')),
        body: const Center(child: Text('No resource data provided.')),
      );
    }

    final item = _resource!;
    final dateStr =
        '${item.createdAt.day}/${item.createdAt.month}/${item.createdAt.year}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resource Details'),
        actions: [
          IconButton(
            tooltip: 'Bookmark',
            icon: Icon(
              item.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
            ),
            onPressed: _toggleBookmark,
          ),
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final updated = await Navigator.pushNamed(
                context,
                '/add-resource',
                arguments: item,
              );
              if (updated is Resource) {
                setState(() => _resource = updated);
              }
            },
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(
                      label: Text(item.category),
                      avatar: const Icon(Icons.category_outlined, size: 18),
                    ),
                    Chip(
                      label: Text('Semester ${item.semester}'),
                      avatar: const Icon(Icons.school_outlined, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  item.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Subject: ${item.subject}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Added on: $dateStr',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
                const Divider(height: 28),
                const Text(
                  'Description & Notes',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  item.description.isEmpty
                      ? 'No description provided.'
                      : item.description,
                  style: const TextStyle(fontSize: 15, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
