import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/utils/friendly_error.dart';
import '../../../core/widgets/fade_slide_in.dart';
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
            tabs: [
              Tab(text: 'Received'),
              Tab(text: 'Sent'),
            ],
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

  // Ask first, then accept or reject. Shows a message if it fails.
  Future<void> _answer(
    BuildContext context,
    MentorshipRequest r,
    String status,
  ) async {
    final accept = status == 'accepted';
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(accept ? 'Accept request?' : 'Reject request?'),
        content: Text(
          accept
              ? '${r.fromName} will see that you accepted.'
              : '${r.fromName} will see that you rejected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(accept ? 'Accept' : 'Reject'),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;

    try {
      await service.updateStatus(r.id, status);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(accept ? 'Request accepted' : 'Request rejected'),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update the request. Please try again.'),
          ),
        );
      }
    }
  }

  Future<void> _cancel(BuildContext context, MentorshipRequest r) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel request?'),
        content: const Text(
          'The mentor will no longer see this request. '
          'You can send a new one later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel request'),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    try {
      await service.cancelRequest(r.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Request cancelled')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(e, action: 'cancel it'))),
        );
      }
    }
  }

  Widget _statusLabel(String status) {
    final color = _color(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status[0].toUpperCase() + status.substring(1),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _menu(BuildContext context, MentorshipRequest r) {
    final otherUid = received ? r.fromUid : r.toUid;
    final otherName = received ? r.fromName : 'this user';
    return PopupMenuButton<String>(
      onSelected: (value) async {
        if (value == 'block') {
          final blocked = await blockUserFlow(
            context,
            service,
            otherUid,
            otherName,
          );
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
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                friendlyError(snapshot.error, action: 'load requests'),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        if (items.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 56,
                  color: Theme.of(context).disabledColor,
                ),
                const SizedBox(height: 8),
                Text(
                  received
                      ? 'No one has sent you a request yet'
                      : 'You have not sent any requests yet',
                ),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          itemBuilder: (context, i) {
            final r = items[i];
            Widget trailing;
            if (received && r.status == 'pending') {
              trailing = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.check, color: Colors.green),
                    tooltip: 'Accept',
                    onPressed: () => _answer(context, r, 'accepted'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    tooltip: 'Reject',
                    onPressed: () => _answer(context, r, 'rejected'),
                  ),
                  _menu(context, r),
                ],
              );
            } else if (!received && r.status == 'pending') {
              trailing = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _statusLabel(r.status),
                  IconButton(
                    icon: const Icon(Icons.undo),
                    tooltip: 'Cancel request',
                    onPressed: () => _cancel(context, r),
                  ),
                  _menu(context, r),
                ],
              );
            } else {
              trailing = Row(
                mainAxisSize: MainAxisSize.min,
                children: [_statusLabel(r.status), _menu(context, r)],
              );
            }

            return FadeSlideIn(
              key: ValueKey(r.id),
              index: i,
              child: Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: received
                      ? Text(r.fromName)
                      : FutureBuilder<String>(
                          future: service.nameOf(r.toUid),
                          builder: (context, s) => Text(s.data ?? '...'),
                        ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          r.topic.isEmpty
                              ? r.subject
                              : '${r.subject} - ${r.topic}',
                          if (r.message.isNotEmpty) r.message,
                        ].join('\n'),
                      ),
                      // After accepting, the student sees how to reach the mentor
                      if (!received &&
                          r.status == 'accepted' &&
                          r.mentorEmail.isNotEmpty)
                        _ContactChip(email: r.mentorEmail),
                    ],
                  ),
                  isThreeLine: r.message.isNotEmpty,
                  // Buttons change to the status label with a fade
                  trailing: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: KeyedSubtree(
                      key: ValueKey(r.status),
                      child: trailing,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// Shows the mentor's university email with a copy button
class _ContactChip extends StatelessWidget {
  final String email;
  const _ContactChip({required this.email});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: ActionChip(
        avatar: const Icon(Icons.email_outlined, size: 18),
        label: Text(email, overflow: TextOverflow.ellipsis),
        tooltip: 'Copy email',
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: email));
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Email copied')));
          }
        },
      ),
    );
  }
}
