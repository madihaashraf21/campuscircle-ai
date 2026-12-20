import 'package:flutter/material.dart';

import '../../../core/utils/friendly_error.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../models/mentor.dart';
import '../services/mentorship_service.dart';

class MentorsScreen extends StatefulWidget {
  const MentorsScreen({super.key});

  @override
  State<MentorsScreen> createState() => _MentorsScreenState();
}

class _MentorsScreenState extends State<MentorsScreen> {
  final _service = MentorshipService();
  late Stream<List<Mentor>> _stream = _service.seniors();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Senior Students')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Search by name, subject or semester',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Mentor>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        friendlyError(snapshot.error, action: 'load mentors'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final q = _query.trim().toLowerCase();
                final mentors = snapshot.data!.where((m) {
                  return m.name.toLowerCase().contains(q) ||
                      m.subjects.any((s) => s.toLowerCase().contains(q)) ||
                      m.semester.toString() == q ||
                      'semester ${m.semester}' == q;
                }).toList();

                if (mentors.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_search,
                            size: 56,
                            color: Theme.of(context).disabledColor,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            q.isEmpty
                                ? 'No seniors from your university yet'
                                : 'No mentors match "$q"',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: mentors.length,
                  itemBuilder: (context, i) {
                    final m = mentors[i];
                    return FadeSlideIn(
                      key: ValueKey(m.uid),
                      index: i,
                      child: Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        child: ListTile(
                          // Hero: the avatar flies into the details screen
                          leading: Hero(
                            tag: 'mentor-avatar-${m.uid}',
                            child: CircleAvatar(
                              child: Text(m.name.isEmpty ? '?' : m.name[0]),
                            ),
                          ),
                          title: Text(m.name),
                          subtitle: Text(
                            '${m.department} - Semester ${m.semester}\n${m.subjects.join(', ')}',
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _MatchBadge(score: m.matchScore),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                          onTap: () async {
                            await Navigator.pushNamed(
                              context,
                              '/mentor-details',
                              arguments: m,
                            );
                            // reload the list when coming back (e.g. after a block)
                            if (mounted) {
                              setState(() => _stream = _service.seniors());
                            }
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchBadge extends StatelessWidget {
  final int score;
  const _MatchBadge({required this.score});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TweenAnimationBuilder<int>(
        tween: IntTween(begin: 0, end: score),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOut,
        builder: (context, value, _) => Text(
          '$value% Match',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: scheme.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}
