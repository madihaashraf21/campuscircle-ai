import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/repositories/firestore_resource_repository.dart';

class AddResourceScreen extends StatefulWidget {
  const AddResourceScreen({super.key});

  @override
  State<AddResourceScreen> createState() => _AddResourceScreenState();
}

class _AddResourceScreenState extends State<AddResourceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _subjectController = TextEditingController();
  final _linkController = TextEditingController();
  final _contentController = TextEditingController();

  final FirestoreResourceRepository _firestoreRepo =
      FirestoreResourceRepository();

  int _selectedSemester = 1;
  String _selectedCategory = 'Notes';
  bool _isSubmitting = false;
  bool _initializedArgs = false;
  CampusResource? _editingResource;

  final List<int> _semesters = List.generate(8, (i) => i + 1);

  final List<String> _categories = ['Notes', 'Past Paper'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedArgs) return;
    _initializedArgs = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is CampusResource) {
      _editingResource = args;
      _titleController.text = args.title;
      _subjectController.text = args.subject;
      _linkController.text = args.link ?? '';
      _contentController.text = args.content;
      if (_semesters.contains(args.semester)) {
        _selectedSemester = args.semester;
      }
      if (_categories.contains(args.category)) {
        _selectedCategory = args.category;
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    _linkController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submitResource() async {
    if (!_formKey.currentState!.validate()) return;

    final linkText = _linkController.text.trim();
    final contentText = _contentController.text.trim();

    if (linkText.isEmpty && contentText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please provide either a Drive link or study notes.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      if (_editingResource != null) {
        await _firestoreRepo.updateCampusResource(
          resourceId: _editingResource!.id,
          title: _titleController.text.trim(),
          subject: _subjectController.text.trim(),
          semester: _selectedSemester,
          category: _selectedCategory,
          content: contentText,
          link: linkText.isEmpty ? null : linkText,
        );
      } else {
        await _firestoreRepo.addCampusResource(
          title: _titleController.text.trim(),
          subject: _subjectController.text.trim(),
          semester: _selectedSemester,
          category: _selectedCategory,
          content: contentText,
          link: linkText.isEmpty ? null : linkText,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _editingResource != null
                ? 'Resource updated successfully!'
                : 'Resource shared with your campus!',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save resource: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _editingResource != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Resource' : 'Share Campus Resource'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.teal.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.school_outlined, color: Colors.teal),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Visible to all verified students from your university.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Colors.teal,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Title *',
                    hintText: 'e.g., SQE Mid-Term Past Paper 2025',
                    prefixIcon: Icon(Icons.title),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? 'Please enter a title'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _subjectController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Subject *',
                    hintText: 'e.g., Software Quality Engineering',
                    prefixIcon: Icon(Icons.book_outlined),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? 'Please enter a subject'
                      : null,
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 360) {
                      return Column(
                        children: [
                          _buildCategoryDropdown(),
                          const SizedBox(height: 14),
                          _buildSemesterDropdown(),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: _buildCategoryDropdown()),
                        const SizedBox(width: 12),
                        Expanded(child: _buildSemesterDropdown()),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _linkController,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Paper / Notes link (Google Drive)',
                    hintText: 'https://google.com...',
                    helperText: 'Upload PDF/photos to Drive with "Anyone with the link" access',
                    helperMaxLines: 2,
                    prefixIcon: Icon(Icons.link),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return null;
                    final uri = Uri.tryParse(val.trim());
                    if (uri == null ||
                        (!uri.isScheme('http') && !uri.isScheme('https'))) {
                      return 'Enter a valid URL starting with http:// or https://';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _contentController,
                  maxLines: 5,
                  minLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description / Study Notes (Optional)',
                    hintText: 'Add a short note about this paper, or paste full study notes for AI Quiz generation...',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submitResource,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          isEditing ? Icons.save_outlined : Icons.cloud_upload,
                        ),
                  label: Text(
                    _isSubmitting
                        ? 'Saving...'
                        : (isEditing ? 'Update Resource' : 'Publish Resource'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField(
      initialValue: _selectedCategory,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Category',
        prefixIcon: Icon(Icons.category_outlined),
      ),
      items: _categories
          .map(
            (c) => DropdownMenuItem(
              value: c,
              child: Text(c, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (val) {
        if (val != null) setState(() => _selectedCategory = val);
      },
    );
  }

  Widget _buildSemesterDropdown() {
    return DropdownButtonFormField(
      initialValue: _selectedSemester,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Semester',
        prefixIcon: Icon(Icons.format_list_numbered),
      ),
      items: _semesters
          .map(
            (s) => DropdownMenuItem(
              value: s,
              child: Text('Semester $s', overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (val) {
        if (val != null) setState(() => _selectedSemester = val);
      },
    );
  }
}
