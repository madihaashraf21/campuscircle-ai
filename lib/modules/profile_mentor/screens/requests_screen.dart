import 'package:flutter/material.dart';
import '../models/mentorship_request.dart';
import '../services/mentorship_service.dart';

class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = MentorshipService();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mentorship Requests'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Received'), Tab(text: 'Sent')],
          ),
        ),
        body: TabBarView(
          children: [
            _RequestList(
                stream: service.received(), service: service, received: true),
            _RequestList(
                stream: service.sent(), service: service, received: false),
          ],
        ),
      ),
    );
  }
}

class _RequestList extends StatelessWidget {
  final Stream<List<MentorshipRequest>> stream;
  final MentorshipService service;
  final bool received;

  const _RequestList({
    required this.stream,
    required this.service,
    required this.received,
  });

  Color _color(String status) {
    switch (status) {
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MentorshipRequest>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        if (items.isEmpty) {
          return const Center(child: Text('No requests yet'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          itemBuilder: (context, i) {
            final r = items[i];
            final chip = Chip(
              label: Text(r.status),
              side: BorderSide(color: _color(r.status)),
            );

            Widget trailing = chip;
            if (received && r.status == 'pending') {
              trailing = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.check, color: Colors.green),
                    onPressed: () => service.updateStatus(r.id, 'accepted'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () => service.updateStatus(r.id, 'rejected'),
                  ),
                ],
              );
            }

            return Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: received
                    ? Text(r.fromName)
                    : FutureBuilder<String>(
                        future: service.nameOf(r.toUid),
                        builder: (context, s) => Text(s.data ?? '...'),
                      ),
                subtitle: Text(
                    r.message.isEmpty ? r.subject : '${r.subject}\n${r.message}'),
                isThreeLine: r.message.isNotEmpty,
                trailing: trailing,
              ),
            );
          },
        );
      },
    );
  }
}