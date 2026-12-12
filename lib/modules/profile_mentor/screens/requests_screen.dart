import 'package:flutter/material.dart';
import '../models/mentorship_request.dart';
import '../services/mentorship_service.dart';
import '../widgets/safety_actions.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  final _service = MentorshipService();
  late Stream<List<MentorshipRequest>> _received = _service.received();
  late Stream<List<MentorshipRequest>> _sent = _service.sent();

  // Reload both lists after a block
  void _refresh() {
    setState(() {
      _received = _service.received();
      _sent = _service.sent();
    });
  }

  @override
  Widget build(BuildContext context) {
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
              stream: _received,
              service: _service,
              received: true,
              onChanged: _refresh,
            ),
            _RequestList(
              stream: _sent,
              service: _service,
              received: false,
              onChanged: _refresh,
            ),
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
  final VoidCallback onChanged;

  const _RequestList({
    required this.stream,
    required this.service,
    required this.received,
    required this.onChanged,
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

  Widget _menu(BuildContext context, MentorshipRequest r) {
    final otherUid = received ? r.fromUid : r.toUid;
    final otherName = received ? r.fromName : 'this user';
    return PopupMenuButton<String>(
      onSelected: (value) async {
        if (value == 'block') {
          final blocked =
              await blockUserFlow(context, service, otherUid, otherName);
          if (blocked) onChanged();
        } else {
          await reportUserFlow(context, service, otherUid);
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'block', child: Text('Block')),
        PopupMenuItem(value: 'report', child: Text('Report')),
      ],
    );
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

            Widget trailing;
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
                  _menu(context, r),
                ],
              );
            } else {
              trailing = Row(
                mainAxisSize: MainAxisSize.min,
                children: [chip, _menu(context, r)],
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
