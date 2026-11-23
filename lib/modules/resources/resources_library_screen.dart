import 'package:flutter/material.dart';
import '../../core/models/resource.dart';
import '../../core/repositories/sqlite_resource_repository.dart';

class ResourcesLibraryScreen extends StatefulWidget {
  const ResourcesLibraryScreen({super.key});

  @override
  State<ResourcesLibraryScreen> createState() => _ResourcesLibraryScreenState();
}

class _ResourcesLibraryScreenState extends State<ResourcesLibraryScreen> {
  final SqliteResourceRepository _repository = SqliteResourceRepository();
  final TextEditingController _searchController = TextEditingController();

  List<Resource> _resources = [];
  bool _isLoading = true;
  String _selectedCategory = 'All';
  int? _selectedSemester;

  final List<String> _categories = ['All', 'Notes', 'Past Paper'];
    final List<int> _semesters = List.generate(8, (i) => i + 1);


  @override
  void initState() {
    super.initState();
    _loadResources();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadResources() async {
    setState(() => _isLoading = true);
    try {
      final results = await _repository.search(
        query: _searchController.text,
        category: _selectedCategory == 'All' ? null : _selectedCategory,
        semester: _selectedSemester,
      );
      if (mounted) {
        setState(() {
          _resources = results;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading resources: $e')),
        );
      }
    }
  }

  Future<void> _toggleBookmark(Resource resource) async {
    if (resource.id == null) return;
    final newValue = !resource.isBookmarked;
    await _repository.setBookmark(resource.id!, newValue);
    await _loadResources();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newValue
                ? 'Added to Saved Resources'
                : 'Removed from Saved Resources',
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Resources'),
        actions: [
          IconButton(
            tooltip: 'Saved Resources',
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () async {
              await Navigator.pushNamed(context, '/saved-resources');
              _loadResources();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by title, subject, or topic...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _loadResources();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (_) => _loadResources(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories.map((cat) {
                        final isSelected = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(cat),
                            selected: isSelected,
                            onSelected: (_) {
                              setState(() => _selectedCategory = cat);
                              _loadResources();
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<int?>(
                  value: _selectedSemester,
                  hint: const Text('Sem'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All Sem'),
                    ),
                    ..._semesters.map(
                      (s) => DropdownMenuItem<int?>(
                        value: s,
                        child: Text('Sem $s'),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    setState(() => _selectedSemester = val);
                    _loadResources();
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _resources.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.menu_book_outlined,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No study resources found',
                              style: TextStyle(fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tap + to upload notes or past papers',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadResources,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _resources.length,
                          itemBuilder: (context, index) {
                            final item = _resources[index];
                            final isNotes = item.category == 'Notes';
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: isNotes
                                      ? Colors.blue.shade100
                                      : Colors.orange.shade100,
                                  child: Icon(
                                    isNotes
                                        ? Icons.description_outlined
                                        : Icons.quiz_outlined,
                                    color: isNotes
                                        ? Colors.blue.shade800
                                        : Colors.orange.shade800,
                                  ),
                                ),
                                title: Text(
                                  item.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    '${item.subject} • Semester ${item.semester} • ${item.category}',
                                  ),
                                ),
                                trailing: IconButton(
                                  icon: Icon(
                                    item.isBookmarked
                                        ? Icons.bookmark
                                        : Icons.bookmark_border,
                                    color: item.isBookmarked
                                        ? Theme.of(context).colorScheme.primary
                                        : null,
                                  ),
                                  onPressed: () => _toggleBookmark(item),
                                ),
                                onTap: () async {
                                  await Navigator.pushNamed(
                                    context,
                                    '/resource-details',
                                    arguments: item,
                                  );
                                  _loadResources();
                                },
                              ),
);
},
),
),
),
],
),
floatingActionButton: FloatingActionButton.extended(
onPressed: () async {
final added = await Navigator.pushNamed(context, '/add-resource');
if (added == true) {
_loadResources();
}
},
icon: const Icon(Icons.add),
label: const Text('Add Resource'),
),
);
}
}