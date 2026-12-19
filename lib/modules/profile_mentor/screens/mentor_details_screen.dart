import 'package:flutter/material.dart';

import '../models/mentor.dart';
import '../services/mentorship_service.dart';
import '../widgets/safety_actions.dart';

class MentorDetailsScreen extends StatefulWidget {
  const MentorDetailsScreen({super.key});

  @override
  State<MentorDetailsScreen> createState() => _MentorDetailsScreenState();
}

class _MentorDetailsScreenState extends State<MentorDetailsScreen> {
  final _service = MentorshipService();
  final _topicController = TextEditingController();
  final _messageController = TextEditingController();
  String? _subject;
  bool _sending = false;
  bool _sent = false;

  @override
  void dispose() {
    _topicController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _sendRequest(Mentor mentor) async {
    if (_subject == null) {
      _showMessage('Please select a subject');
      return;
    }
    setState(() => _sending = true);
    try {
      await _service.sendRequest(
        mentor: mentor,
        subject: _subject!,
        topic: _topicController.text,
        message: _messageController.text.trim(),
      );
      _topicController.clear();
      _messageController.clear();
      _sent = true;
      _showMessage('Request sent');
    } on MentorshipException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage('Could not send request: $e');
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final mentor = ModalRoute.of(context)!.settings.arguments as Mentor;
    // if the mentor has no subjects, show a "General" option
    final subjects = mentor.subjects.isEmpty ? ['General'] : mentor.subjects;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mentor Details'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'block') {
                final blocked = await blockUserFlow(
                  context,
                  _service,
                  mentor.uid,
                  mentor.name,
                );
                if (blocked && context.mounted) Navigator.pop(context);
              } else {
                await reportUserFlow(context, _service, mentor.uid);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'block', child: Text('Block')),
              PopupMenuItem(value: 'report', child: Text('Report')),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Text(mentor.name.isEmpty ? '?' : mentor.name[0]),
                ),
                title: Text(mentor.name),
                subtitle: Text(
                  '${mentor.department} - Semester ${mentor.semester}\n${mentor.matchScore}% Match',
                ),
                isThreeLine: true,
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _subject,
              hint: const Text('Select subject'),
              decoration: const InputDecoration(
                labelText: 'Subject',
                border: OutlineInputBorder(),
              ),
              items: subjects
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (value) => setState(() => _subject = value),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _topicController,
              maxLength: MentorshipService.maxTopicLength,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Topic',
                hintText: 'e.g. Linked lists, Normalization',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _messageController,
              maxLines: 4,
              maxLength: MentorshipService.maxMessageLength,
              decoration: const InputDecoration(
                labelText: 'Message (required, max 200 characters)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _sending || _sent
                    ? null
                    : () => _sendRequest(mentor),
                child: Text(
                  _sent
                      ? 'Request Sent ✓'
                      : _sending
                      ? 'Sending...'
                      : 'Send Request',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
