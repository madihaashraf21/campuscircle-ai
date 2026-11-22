import 'package:flutter/material.dart';
import '../models/mentor.dart';
import '../services/mentorship_service.dart';

class MentorsScreen extends StatefulWidget {
  const MentorsScreen({super.key});

  @override
  State<MentorsScreen> createState() => _MentorsScreenState();
}

class _MentorsScreenState extends State<MentorsScreen> {
  final _service = MentorshipService();
  late final Stream<List<Mentor>> _stream = _service.seniors();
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
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final q = _query.trim().toLowerCase();
                final mentors = snapshot.data!.where((m) {
                  // do not show the user their own name
                  if (m.uid == _service.uid) return false;
                  return m.name.toLowerCase().contains(q) ||
                      m.subjects.any((s) => s.toLowerCase().contains(q)) ||
                      m.semester.toString() == q ||
                      'semester ${m.semester}' == q;
                }).toList();

                if (mentors.isEmpty) {
                  return const Center(child: Text('No mentors found'));
                }
                return ListView.builder(
                  itemCount: mentors.length,
                  itemBuilder: (context, i) {
                    final m = mentors[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                            child: Text(m.name.isEmpty ? '?' : m.name[0])),
                        title: Text(m.name),
                        subtitle: Text(
                            '${m.department} - Semester ${m.semester}\n${m.subjects.join(', ')}'),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/mentor-details',
                          arguments: m,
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