import 'package:flutter/material.dart';
import '../../core/models/resource.dart';
import '../../core/repositories/sqlite_resource_repository.dart';

class AddResourceScreen extends StatefulWidget {
  const AddResourceScreen({super.key});

  @override
  State<AddResourceScreen> createState() => _AddResourceScreenState();
}

class _AddResourceScreenState extends State<AddResourceScreen> {
  final _formKey = GlobalKey<FormState>();
  final SqliteResourceRepository _repository = SqliteResourceRepository();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  int _selectedSemester = 1;
  String _selectedCategory = 'Notes';
  bool _isSaving = false;
  Resource? _existingResource;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Resource) {
        _existingResource = args;
        _titleController.text = args.title;
        _subjectController.text = args.subject;
        _descriptionController.text = args.description;
        _selectedSemester = args.semester;
        _selectedCategory = args.category;
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveResource() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      if (_existingResource == null) {
        final newResource = Resource(
          title: _titleController.text.trim(),
          subject: _subjectController.text.trim(),
          semester: _selectedSemester,
          category: _selectedCategory,
          description: _descriptionController.text.trim(),
          createdAt: DateTime.now(),
        );
        await _repository.insert(newResource);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Resource added successfully!')),
          );
          Navigator.pop(context, true);
        }
      } else {
        final updatedResource = _existingResource!.copyWith(
          title: _titleController.text.trim(),
          subject: _subjectController.text.trim(),
          semester: _selectedSemester,
          category: _selectedCategory,
          description: _descriptionController.text.trim(),
        );
        await _repository.update(updatedResource);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Resource updated successfully!')),
          );
          Navigator.pop(context, updatedResource);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save resource: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _existingResource != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Resource' : 'Add Study Resource'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Resource Title *',
                  hintText: 'e.g. Data Structures Mid-Term Notes',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a title';
                  }
                  if (value.trim().length < 3) {
                    return 'Title must be at least 3 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _subjectController,
                decoration: const InputDecoration(
                  labelText: 'Subject Name *',
                  hintText: 'e.g. Object Oriented Programming',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a subject name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Notes', child: Text('Notes')),
                        DropdownMenuItem(
                          value: 'Past Paper',
                          child: Text('Past Paper'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedCategory = val);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _selectedSemester,
                      decoration: const InputDecoration(
                        labelText: 'Semester',
                        border: OutlineInputBorder(),
                      ),
                      items: List.generate(
                        8,
                        (i) => DropdownMenuItem(
                          value: i + 1,
                          child: Text('Semester ${i + 1}'),
                        ),
                      ),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedSemester = val);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description / Notes Content *',
                  hintText: 'Write key topics, summary, or resource details...',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter description or notes content';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSaving ? null : _saveResource,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(isEditing ? 'Update Resource' : 'Save Resource'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
