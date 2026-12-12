import 'package:flutter/material.dart';
import '../services/profile_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = ProfileService();
  final _nameController = TextEditingController();
  final _universityController = TextEditingController();
  final _departmentController = TextEditingController();
  final _subjectsController = TextEditingController();
  final _skillsController = TextEditingController();
  int _semester = 1;
  bool _isSenior = false;
  bool _hideFromMentors = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _universityController.dispose();
    _departmentController.dispose();
    _subjectsController.dispose();
    _skillsController.dispose();
    super.dispose();
  }

  // Only Semester 5+ students can be seniors
  bool get _canBeSenior => _semester >= 5;

  List<String> _split(String text) => text
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  Future<void> _loadProfile() async {
    try {
      final data = await _service.load();
      if (data != null) {
        _nameController.text = data['name'] ?? '';
        _universityController.text = data['university'] ?? '';
        _departmentController.text = data['department'] ?? '';
        _semester = (data['semester'] as num?)?.toInt() ?? 1;
        _subjectsController.text =
            List<String>.from(data['subjects'] ?? []).join(', ');
        _skillsController.text =
            List<String>.from(data['skills'] ?? []).join(', ');
        _isSenior = (data['isSenior'] ?? false) && _semester >= 5;
        _hideFromMentors = _isSenior && (data['hideFromMentors'] ?? false);
      }
    } catch (e) {
      _showMessage('Could not load profile: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _service.save(
        name: _nameController.text.trim(),
        university: _universityController.text.trim(),
        department: _departmentController.text.trim(),
        semester: _semester,
        subjects: _split(_subjectsController.text),
        skills: _split(_skillsController.text),
        isSenior: _isSenior && _canBeSenior,
        hideFromMentors: _isSenior && _canBeSenior && _hideFromMentors,
      );
      _showMessage('Profile saved');
    } catch (e) {
      _showMessage('Could not save profile: $e');
    }
    if (mounted) setState(() => _saving = false);
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Widget _field(String label, TextEditingController controller,
      {bool required = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (required && (value == null || value.trim().isEmpty)) {
            return '$label is required';
          }
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Student Profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _field('Name', _nameController),
                    _field('University', _universityController),
                    _field('Department', _departmentController),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: DropdownButtonFormField<int>(
                        initialValue: _semester,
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
                        onChanged: (value) => setState(() {
                          _semester = value!;
                          if (!_canBeSenior) {
                            _isSenior = false;
                            _hideFromMentors = false;
                          }
                        }),
                      ),
                    ),
                    _field('Subjects (comma separated)', _subjectsController,
                        required: false),
                    _field('Skills (comma separated)', _skillsController,
                        required: false),
                    SwitchListTile(
                      title: const Text('I am a senior (available as mentor)'),
                      subtitle: _canBeSenior
                          ? null
                          : const Text('Available from Semester 5'),
                      value: _isSenior,
                      onChanged: _canBeSenior
                          ? (value) => setState(() {
                                _isSenior = value;
                                if (!value) _hideFromMentors = false;
                              })
                          : null,
                    ),
                    if (_isSenior)
                      SwitchListTile(
                        title: const Text('Hide me from mentor list'),
                        subtitle:
                            const Text('Students will not see you in the mentor list'),
                        value: _hideFromMentors,
                        onChanged: (value) =>
                            setState(() => _hideFromMentors = value),
                      ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(_saving ? 'Saving...' : 'Save Profile'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}