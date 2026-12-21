import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/models/resource.dart';
import '../../core/repositories/firestore_resource_repository.dart';
import '../../core/repositories/sqlite_resource_repository.dart';
import '../../core/utils/friendly_error.dart';

class ResourcesLibraryScreen extends StatefulWidget {
  const ResourcesLibraryScreen({super.key});

  @override
  State<ResourcesLibraryScreen> createState() => _ResourcesLibraryScreenState();
}

class _ResourcesLibraryScreenState extends State<ResourcesLibraryScreen> {
  final FirestoreResourceRepository firestoreRepo =
      FirestoreResourceRepository();
  final SqliteResourceRepository localRepo = SqliteResourceRepository();
  final TextEditingController searchController = TextEditingController();

  late final Stream<List<CampusResource>> campusStream;

  Timer? debounceTimer;
  String debouncedQuery = '';
  String? selectedCategory;
  int? selectedSemester;
  String selectedSubject = 'All';

  Set<String> bookmarkedKeys = {};

  @override
  void initState() {
    super.initState();
    campusStream = firestoreRepo.watchCampusResources();
    loadLocalBookmarks();
  }

  @override
  void dispose() {
    debounceTimer?.cancel();
    searchController.dispose();
    super.dispose();
  }

  String localKey(Resource r) =>
      '${r.title}-${r.subject}-${r.semester}-${r.createdAt.toIso8601String()}';

  String campusKey(CampusResource r) =>
      '${r.title}-${r.subject}-${r.semester}-${r.createdAt.toIso8601String()}';

  bool isSameResource(Resource local, CampusResource campus) {
    return local.createdAt.toIso8601String() ==
            campus.createdAt.toIso8601String() &&
        local.subject == campus.subject &&
        local.semester == campus.semester;
  }

  Future<void> loadLocalBookmarks() async {
    try {
      final saved = await localRepo.getBookmarked();
      if (!mounted) return;
      setState(() {
        bookmarkedKeys = saved.map(localKey).toSet();
      });
    } catch (e) {
      // Ignore initial local read error
    }
  }

  void onSearchChanged(String value) {
    debounceTimer?.cancel();
    debounceTimer = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      setState(() {
        debouncedQuery = value.trim().toLowerCase();
      });
    });
  }

  Future<void> toggleBookmark(CampusResource item) async {
    try {
      final key = campusKey(item);
      final isCurrentlySaved = bookmarkedKeys.contains(key);
      final allLocal = await localRepo.getAll();

      final existingIndex = allLocal.indexWhere((r) => isSameResource(r, item));

      if (isCurrentlySaved) {
        if (existingIndex != -1 && allLocal[existingIndex].id != null) {
          await localRepo.setBookmark(allLocal[existingIndex].id!, false);
        }
      } else {
        final combinedContent = [
          if (item.link != null && item.link!.trim().isNotEmpty)
            'Link: ${item.link!.trim()}',
          if (item.content.trim().isNotEmpty) item.content.trim(),
        ].join('\n\n');

        if (existingIndex != -1 && allLocal[existingIndex].id != null) {
          await localRepo.update(
            allLocal[existingIndex].copyWith(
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
      }

      await loadLocalBookmarks();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isCurrentlySaved
                ? 'Removed from Saved Resources'
                : 'Saved to phone for offline access',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e, action: 'update bookmark')),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Library'),
        actions: [
          IconButton(
            tooltip: 'Saved Resources (Offline)',
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () async {
              await Navigator.pushNamed(context, '/saved-resources');
              loadLocalBookmarks();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.pushNamed(context, '/add-resource');
        },
        icon: const Icon(Icons.add),
        label: const Text('Share'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: searchController,
              onChanged: onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search title, subject, or author...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          searchController.clear();
                          setState(() => debouncedQuery = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          buildFilterRow(),
          Expanded(
            child: StreamBuilder<List<CampusResource>>(
              stream: campusStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.cloud_off,
                            size: 48,
                            color: colorScheme.error,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            friendlyError(
                              snapshot.error,
                              action: 'load campus resources',
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final allResources = snapshot.data ?? [];

                final subjects = <String>{
                  'All',
                  ...allResources
                      .map((r) => r.subject.trim())
                      .where((s) => s.isNotEmpty),
                }.toList();

                final effectiveSubject = subjects.contains(selectedSubject)
                    ? selectedSubject
                    : 'All';

                final filtered = allResources.where((r) {
                  final matchesCategory =
                      selectedCategory == null ||
                      r.category == selectedCategory;

                  final matchesSemester =
                      selectedSemester == null ||
                      r.semester == selectedSemester;

                  final matchesSubject =
                      effectiveSubject == 'All' ||
                      r.subject.toLowerCase() == effectiveSubject.toLowerCase();

                  final matchesQuery =
                      debouncedQuery.isEmpty ||
                      r.title.toLowerCase().contains(debouncedQuery) ||
                      r.subject.toLowerCase().contains(debouncedQuery) ||
                      r.authorName.toLowerCase().contains(debouncedQuery);

                  return matchesCategory &&
                      matchesSemester &&
                      matchesSubject &&
                      matchesQuery;
                }).toList();

                return Column(
                  children: [
                    if (subjects.length > 1)
                      buildSubjectChips(subjects, effectiveSubject),
                    Expanded(
                      child: filtered.isEmpty
                          ? buildEmptyState()
                          : ListView.builder(
                              key: const PageStorageKey('campus_library_list'),
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) {
                                final item = filtered[index];
                                final isSaved = bookmarkedKeys.contains(
                                  campusKey(item),
                                );
                                return buildResourceCard(item, isSaved);
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildFilterRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('All Types'),
            selected: selectedCategory == null,
            onSelected: (val) => setState(() => selectedCategory = null),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Notes'),
            selected: selectedCategory == 'Notes',
            onSelected: (val) => setState(
              () => selectedCategory = selectedCategory == 'Notes'
                  ? null
                  : 'Notes',
            ),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Past Paper'),
            selected: selectedCategory == 'Past Paper',
            onSelected: (val) => setState(
              () => selectedCategory = selectedCategory == 'Past Paper'
                  ? null
                  : 'Past Paper',
            ),
          ),
          const SizedBox(width: 12),
          Container(height: 24, width: 1, color: Colors.grey.shade300),
          const SizedBox(width: 12),
          ChoiceChip(
            label: const Text('All Semesters'),
            selected: selectedSemester == null,
            onSelected: (val) => setState(() => selectedSemester = null),
          ),
          ...List.generate(8, (i) {
            final sem = i + 1;
            return Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ChoiceChip(
                label: Text('Sem $sem'),
                selected: selectedSemester == sem,
                onSelected: (val) => setState(
                  () => selectedSemester = selectedSemester == sem ? null : sem,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget buildSubjectChips(List subjects, String effectiveSubject) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: subjects.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final subj = subjects[index];
          return FilterChip(
            label: Text(subj),
            selected: effectiveSubject == subj,
            onSelected: (val) => setState(() => selectedSubject = subj),
          );
        },
      ),
    );
  }

  Widget buildResourceCard(CampusResource item, bool isSaved) {
    final isPastPaper = item.category == 'Past Paper';
    final colorScheme = Theme.of(context).colorScheme;
    final accentColor = isPastPaper
        ? colorScheme.secondary
        : colorScheme.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          await Navigator.pushNamed(
            context,
            '/resource-details',
            arguments: item,
          );
          loadLocalBookmarks();
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isPastPaper
                          ? Icons.description_outlined
                          : Icons.menu_book_outlined,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.subject} • Semester ${item.semester}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: isSaved ? 'Remove Bookmark' : 'Save Offline',
                    icon: Icon(
                      isSaved ? Icons.bookmark : Icons.bookmark_border,
                      color: isSaved ? colorScheme.primary : null,
                    ),
                    onPressed: () => toggleBookmark(item),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  badge(item.category, accentColor),
                  if (item.link != null && item.link!.trim().isNotEmpty)
                    badge('Drive Link', colorScheme.tertiary),
                  Text(
                    'By ${item.authorName}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.folder_open_outlined,
              size: 56,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              'No resources found',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Try clearing filters or share the first note with your campus!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
