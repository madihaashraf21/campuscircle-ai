import 'package:flutter/material.dart';

import '../../core/repositories/firestore_resource_repository.dart';
import '../../core/utils/friendly_error.dart';

class AddResourceScreen extends StatefulWidget {
  const AddResourceScreen({super.key});

  @override
  State<AddResourceScreen> createState() => _AddResourceScreenState();
}

class _AddResourceScreenState extends State<AddResourceScreen> {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final subjectController = TextEditingController();
  final linkController = TextEditingController();
  final contentController = TextEditingController();

  final FirestoreResourceRepository firestoreRepo =
      FirestoreResourceRepository();

  int selectedSemester = 1;
  String selectedCategory = 'Notes';
  bool isSubmitting = false;
  bool initializedArgs = false;
  CampusResource? editingResource;

  final List<int> semesters = List.generate(8, (i) => i + 1);
  final List<String> categories = ['Notes', 'Past Paper'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initializedArgs) return;
    initializedArgs = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is CampusResource) {
      editingResource = args;
      titleController.text = args.title;
      subjectController.text = args.subject;
      linkController.text = args.link ?? '';
      contentController.text = args.content;
      if (semesters.contains(args.semester)) {
        selectedSemester = args.semester;
      }
      if (categories.contains(args.category)) {
        selectedCategory = args.category;
      }
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    subjectController.dispose();
    linkController.dispose();
    contentController.dispose();
    super.dispose();
  }

  Future<void> submitResource() async {
    if (!formKey.currentState!.validate()) return;

    final linkText = linkController.text.trim();
    final contentText = contentController.text.trim();
    final colorScheme = Theme.of(context).colorScheme;

    if (linkText.isEmpty && contentText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Please provide either a Drive link or study notes.',
          ),
          backgroundColor: colorScheme.error,
        ),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      if (editingResource != null) {
        await firestoreRepo.updateCampusResource(
          resourceId: editingResource!.id,
          title: titleController.text.trim(),
          subject: subjectController.text.trim(),
          semester: selectedSemester,
          category: selectedCategory,
          content: contentText,
          link: linkText.isEmpty ? null : linkText,
        );
      } else {
        await firestoreRepo.addCampusResource(
          title: titleController.text.trim(),
          subject: subjectController.text.trim(),
          semester: selectedSemester,
          category: selectedCategory,
          content: contentText,
          link: linkText.isEmpty ? null : linkText,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            editingResource != null
                ? 'Resource updated successfully!'
                : 'Resource shared with your campus!',
          ),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e, action: 'save resource')),
          backgroundColor: colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = editingResource != null;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Resource' : 'Share Campus Resource'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.school_outlined, color: colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Visible to all verified students from your university.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: titleController,
                  maxLength: 120,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Title *',
                    hintText: 'e.g., SQE Mid-Term Past Paper 2025',
                    prefixIcon: Icon(Icons.title),
                  ),
                  validator: (val) {
                    final text = val?.trim() ?? '';
                    if (text.isEmpty) return 'Please enter a title';
                    if (text.length > 120) {
                      return 'Title must be 120 characters or less';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: subjectController,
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
                          buildCategoryDropdown(),
                          const SizedBox(height: 14),
                          buildSemesterDropdown(),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: buildCategoryDropdown()),
                        const SizedBox(width: 12),
                        Expanded(child: buildSemesterDropdown()),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: linkController,
                  maxLength: 500,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Paper / Notes link (Google Drive)',
                    hintText: 'https://drive.google.com/...',
                    helperText: 'Upload PDF/photos to Drive with "Anyone with the link" access',
                    helperMaxLines: 2,
                    prefixIcon: Icon(Icons.link),
                  ),
                  validator: (val) {
                    final text = val?.trim() ?? '';
                    if (text.isEmpty) return null;
                    if (text.length > 500) {
                      return 'Link must be 500 characters or less';
                    }
                    final uri = Uri.tryParse(text);
                    if (uri == null ||
                        (!uri.isScheme('http') && !uri.isScheme('https'))) {
                      return 'Enter a valid URL starting with http:// or https://';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: contentController,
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
                  onPressed: isSubmitting ? null : submitResource,
                  icon: isSubmitting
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
                    isSubmitting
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

  Widget buildCategoryDropdown() {
    return DropdownButtonFormField(
      initialValue: selectedCategory,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Category',
        prefixIcon: Icon(Icons.category_outlined),
      ),
      items: categories
          .map(
            (c) => DropdownMenuItem(
              value: c,
              child: Text(c, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (val) {
        if (val != null) setState(() => selectedCategory = val);
      },
    );
  }

  Widget buildSemesterDropdown() {
    return DropdownButtonFormField(
      initialValue: selectedSemester,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Semester',
        prefixIcon: Icon(Icons.format_list_numbered),
      ),
      items: semesters
          .map(
            (s) => DropdownMenuItem(
              value: s,
              child: Text('Semester $s', overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (val) {
        if (val != null) setState(() => selectedSemester = val);
      },
    );
  }
}
