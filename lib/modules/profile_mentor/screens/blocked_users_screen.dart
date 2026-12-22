import 'package:flutter/material.dart';

import '../../../core/utils/friendly_error.dart';
import '../services/mentorship_service.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  final _service = MentorshipService();
  late Future<List<({String uid, String name})>> _future = _service
      .usersIBlocked();

  void _reload() => setState(() => _future = _service.usersIBlocked());

  Future<void> _unblock(String otherUid, String name) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Unblock $name?'),
        content: const Text(
          'You will see each other again in the mentor list and in requests.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Unblock'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;

    try {
      await _service.unblockUser(otherUid);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$name unblocked')));
      _reload();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, action: 'unblock'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Blocked Users')),
      body: FutureBuilder<List<({String uid, String name})>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  friendlyError(snapshot.error, action: 'load blocked users'),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final users = snapshot.data ?? [];
          if (users.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.block,
                    size: 56,
                    color: Theme.of(context).disabledColor,
                  ),
                  const SizedBox(height: 8),
                  const Text('You have not blocked anyone.'),
                ],
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final u in users)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(u.name.isEmpty ? '?' : u.name[0]),
                    ),
                    title: Text(u.name),
                    trailing: OutlinedButton(
                      onPressed: () => _unblock(u.uid, u.name),
                      child: const Text('Unblock'),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
