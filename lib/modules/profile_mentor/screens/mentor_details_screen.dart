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
    // Only one choice, so pick it for the user
    if (_subject == null && subjects.length == 1) _subject = subjects.first;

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
            _MentorHeader(mentor: mentor),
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
                // The label changes with a small fade
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _sent
                      ? const Row(
                          key: ValueKey('sent'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle, size: 20),
                            SizedBox(width: 8),
                            Text('Request Sent'),
                          ],
                        )
                      : _sending
                      ? const SizedBox(
                          key: ValueKey('sending'),
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Send Request', key: ValueKey('send')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Top card with a big avatar, the mentor's details and match score
class _MentorHeader extends StatelessWidget {
  final Mentor mentor;
  const _MentorHeader({required this.mentor});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Hero(
            tag: 'mentor-avatar-${mentor.uid}',
            child: CircleAvatar(
              radius: 36,
              backgroundColor: Colors.white,
              child: Text(
                mentor.name.isEmpty ? '?' : mentor.name[0],
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            mentor.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${mentor.department} - Semester ${mentor.semester}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          // Match score bar fills up when the screen opens
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: mentor.matchScore / 100),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    backgroundColor: Colors.white24,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${(value * 100).round()}% Match',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
