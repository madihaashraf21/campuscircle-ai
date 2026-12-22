import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/models/resource.dart';
import '../../core/repositories/firestore_resource_repository.dart';
import '../../core/repositories/sqlite_resource_repository.dart';
import '../../core/utils/friendly_error.dart';

class ResourceDetailsScreen extends StatefulWidget {
  const ResourceDetailsScreen({super.key});

  @override
  State<ResourceDetailsScreen> createState() => _ResourceDetailsScreenState();
}

class _ResourceDetailsScreenState extends State<ResourceDetailsScreen> {
  final FirestoreResourceRepository firestoreRepo =
      FirestoreResourceRepository();
  final SqliteResourceRepository localRepo = SqliteResourceRepository();

  bool isBookmarked = false;
  bool isDeleting = false;
  bool checkedBookmark = false;

  CampusResource? campusResource;
  Resource? offlineResource;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (checkedBookmark) return;
    checkedBookmark = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is CampusResource) {
      campusResource = args;
      checkIfBookmarked(args);
    } else if (args is Resource) {
      offlineResource = args;
      isBookmarked = args.isBookmarked;
    }
  }

  bool isSameResource(Resource local, CampusResource campus) {
    return local.createdAt.toIso8601String() ==
            campus.createdAt.toIso8601String() &&
        local.subject == campus.subject &&
        local.semester == campus.semester;
  }

  Future<void> checkIfBookmarked(CampusResource item) async {
    try {
      final saved = await localRepo.getBookmarked();
      final exists = saved.any((r) => isSameResource(r, item));
      if (mounted) setState(() => isBookmarked = exists);
    } catch (e) {
      // Ignore initial check error
    }
  }

  Future<void> toggleBookmark() async {
    final colorScheme = Theme.of(context).colorScheme;
    try {
      if (campusResource != null) {
        final item = campusResource!;
        // The bookmark is matched by date, so wait until Firebase has saved it
        if (item.isPending) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Still saving. Go back and open it again in a moment.',
              ),
            ),
          );
          return;
        }
        final allLocal = await localRepo.getAll();
        final idx = allLocal.indexWhere((r) => isSameResource(r, item));

        if (isBookmarked) {
          if (idx != -1 && allLocal[idx].id != null) {
            await localRepo.setBookmark(allLocal[idx].id!, false);
          }
          if (mounted) setState(() => isBookmarked = false);
        } else {
          final combinedContent = [
            if (item.link != null && item.link!.trim().isNotEmpty)
              'Link: ${item.link!.trim()}',
            if (item.content.trim().isNotEmpty) item.content.trim(),
          ].join('\n\n');

          if (idx != -1 && allLocal[idx].id != null) {
            await localRepo.update(
              allLocal[idx].copyWith(
                title: item.title,
                subject: item.subject,
                semester: item.semester,
                category: item.category,
                description: combinedContent,
                isBookmarked: true,
                createdAt: item.createdAt,
              ),
            );
          } else {
            await localRepo.insert(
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
          if (mounted) setState(() => isBookmarked = true);
        }
      } else if (offlineResource != null && offlineResource!.id != null) {
        await localRepo.setBookmark(offlineResource!.id!, false);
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
            isBookmarked
                ? 'Saved to phone for offline access!'
                : 'Removed from Saved Resources',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e, action: 'update bookmark')),
          backgroundColor: colorScheme.error,
        ),
      );
    }
  }

  Future<void> deleteCampusResource() async {
    final item = campusResource;
    if (item == null) return;
    final colorScheme = Theme.of(context).colorScheme;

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
            style: TextButton.styleFrom(foregroundColor: colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => isDeleting = true);
    try {
      await firestoreRepo.deleteCampusResource(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resource deleted successfully.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e, action: 'delete resource')),
          backgroundColor: colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => isDeleting = false);
    }
  }

  Future<void> openPaperLink(String rawLink) async {
    final cleanLink = rawLink.replaceFirst('Link: ', '').trim();
    final uri = Uri.tryParse(cleanLink);
    final colorScheme = Theme.of(context).colorScheme;

    if (uri == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('This resource link is invalid.'),
          backgroundColor: colorScheme.error,
        ),
      );
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await Clipboard.setData(ClipboardData(text: cleanLink));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open browser. Link copied to clipboard!'),
          ),
        );
      }
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: cleanLink));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e, action: 'open paper link')),
          backgroundColor: colorScheme.error,
        ),
      );
    }
  }

  void generateQuizFromNote(String title, String content) {
    if (content.trim().length < 50) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'This resource needs at least 50 characters of notes to generate a quiz.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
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

  String formatDate(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final campus = campusResource;
    final offline = offlineResource;
    final colorScheme = Theme.of(context).colorScheme;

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
            tooltip: isBookmarked ? 'Remove Bookmark' : 'Save Offline',
            icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: toggleBookmark,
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
              icon: isDeleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline),
              onPressed: isDeleting ? null : deleteCampusResource,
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
                            ?.copyWith(color: colorScheme.primary),
                      ),
                      const Divider(height: 24),
                      Row(
                        children: [
                          const Icon(Icons.person_outline, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Uploaded by $authorName • ${formatDate(createdAt)}',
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
                  onPressed: () => openPaperLink(link!),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open paper'),
                ),
                const SizedBox(height: 6),
                Text(
                  "Can't open it? Ask the uploader to set Drive access to "
                  "'Anyone with the link'.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (notesContent.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => generateQuizFromNote(title, notesContent),
                  icon: const Icon(Icons.quiz),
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
