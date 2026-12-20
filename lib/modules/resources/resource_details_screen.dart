import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_theme.dart';
import '../../core/models/resource.dart';
import '../../core/repositories/firestore_resource_repository.dart';
import '../../core/repositories/sqlite_resource_repository.dart';

class ResourceDetailsScreen extends StatefulWidget {
  const ResourceDetailsScreen({super.key});

  @override
  State<ResourceDetailsScreen> createState() => _ResourceDetailsScreenState();
}

class _ResourceDetailsScreenState extends State<ResourceDetailsScreen> {
  final FirestoreResourceRepository _firestoreRepo =
      FirestoreResourceRepository();
  final SqliteResourceRepository _localRepo = SqliteResourceRepository();

  bool _isBookmarked = false;
  bool _isDeleting = false;
  bool _checkedBookmark = false;

  CampusResource? _campusResource;
  Resource? _offlineResource;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedBookmark) return;
    _checkedBookmark = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is CampusResource) {
      _campusResource = args;
      _checkIfBookmarked(args);
    } else if (args is Resource) {
      _offlineResource = args;
      _isBookmarked = args.isBookmarked;
    }
  }

  Future<void> _checkIfBookmarked(CampusResource item) async {
    try {
      final saved = await _localRepo.getBookmarked();
      final exists = saved.any(
        (r) =>
            r.title == item.title &&
            r.subject == item.subject &&
            r.semester == item.semester,
      );
      if (mounted) setState(() => _isBookmarked = exists);
    } catch (_) {}
  }

  Future<void> _toggleBookmark() async {
    try {
      if (_campusResource != null) {
        final item = _campusResource!;
        final allLocal = await _localRepo.getAll();
        final idx = allLocal.indexWhere(
          (r) =>
              r.title == item.title &&
              r.subject == item.subject &&
              r.semester == item.semester,
        );

        if (_isBookmarked) {
          if (idx != -1 && allLocal[idx].id != null) {
            await _localRepo.delete(allLocal[idx].id!);
          }
          if (mounted) setState(() => _isBookmarked = false);
        } else {
          final combinedContent = [
            if (item.link != null && item.link!.trim().isNotEmpty)
              'Link: ${item.link!.trim()}',
            if (item.content.trim().isNotEmpty) item.content.trim(),
          ].join('\n\n');

          if (idx != -1 && allLocal[idx].id != null) {
            await _localRepo.setBookmark(allLocal[idx].id!, true);
          } else {
            await _localRepo.insert(
              Resource(
                title: item.title,
                subject: item.subject,
                semester: item.semester,
                category: item.category,
                description: combinedContent,
                isBookmarked: true,
                createdAt: item.createdAt,
              ),
            );
          }
          if (mounted) setState(() => _isBookmarked = true);
        }
      } else if (_offlineResource != null && _offlineResource!.id != null) {
        await _localRepo.delete(_offlineResource!.id!);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Removed from Saved Resources')),
        );
        Navigator.pop(context, true);
        return;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isBookmarked
                ? 'Saved to phone for offline access!'
                : 'Removed from Saved Resources',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Bookmark action failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteCampusResource() async {
    final item = _campusResource;
    if (item == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Resource?'),
        content: const Text(
          'This will permanently remove this resource from the campus library.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isDeleting = true);
    try {
      await _firestoreRepo.deleteCampusResource(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Resource deleted successfully.'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete resource: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _openPaperLink(String rawLink) {
    final cleanLink = rawLink.replaceFirst('Link: ', '').trim();
    Clipboard.setData(ClipboardData(text: cleanLink));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Paper / Notes Link'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Link copied to clipboard! Paste it in your browser to view or download:',
            ),
            const SizedBox(height: 12),
            SelectableText(
              cleanLink,
              style: const TextStyle(
                color: Colors.teal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _generateQuizFromNote(String title, String content) {
    if (content.trim().length < 50) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This resource has too little text notes to generate a quiz (minimum 50 characters needed).',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.pushNamed(
      context,
      '/quiz-input',
      arguments: {'focusTopic': title, 'notes': content.trim()},
    );
  }

  String _formatDate(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final campus = _campusResource;
    final offline = _offlineResource;

    if (campus == null && offline == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Resource Details')),
        body: const Center(child: Text('No resource details found.')),
      );
    }

    final title = campus?.title ?? offline!.title;
    final subject = campus?.subject ?? offline!.subject;
    final semester = campus?.semester ?? offline!.semester;
    final category = campus?.category ?? offline!.category;
    final createdAt = campus?.createdAt ?? offline!.createdAt;
    final authorName = campus?.authorName ?? 'Saved Offline';

    String? link = campus?.link;
    String notesContent = campus?.content ?? offline!.description;
    if (link == null && notesContent.startsWith('Link: ')) {
      final lines = notesContent.split('\n\n');
      link = lines.first.replaceFirst('Link: ', '').trim();
      notesContent = lines.length > 1 ? lines.sublist(1).join('\n\n') : '';
    }

    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final isOwner =
        campus != null &&
        currentUid != null &&
        currentUid.isNotEmpty &&
        campus.authorUid == currentUid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resource Details'),
        actions: [
          IconButton(
            tooltip: _isBookmarked ? 'Remove Bookmark' : 'Save Offline',
            icon: Icon(_isBookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: _toggleBookmark,
          ),
          if (isOwner) ...[
            IconButton(
              tooltip: 'Edit Resource',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final updated = await Navigator.pushNamed(
                  context,
                  '/add-resource',
                  arguments: campus,
                );
                if (updated == true && context.mounted) {
                  Navigator.pop(context, true);
                }
              },
            ),
            IconButton(
              tooltip: 'Delete Resource',
              icon: _isDeleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline),
              onPressed: _isDeleting ? null : _deleteCampusResource,
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Chip(label: Text(category)),
                          Chip(label: Text('Semester $semester')),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Subject: $subject',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: Colors.teal),
                      ),
                      const Divider(height: 24),
                      Row(
                        children: [
                          const Icon(Icons.person_outline, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Uploaded by $authorName • ${_formatDate(createdAt)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (link != null && link.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () => _openPaperLink(link!),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open paper'),
                ),
              ],
              if (notesContent.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => _generateQuizFromNote(title, notesContent),
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Generate Quiz from this Note'),
                ),
                const SizedBox(height: 16),
                Text(
                  'Notes / Description',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SelectableText(
                      notesContent,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
