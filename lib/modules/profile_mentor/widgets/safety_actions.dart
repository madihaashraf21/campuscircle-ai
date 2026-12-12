import 'package:flutter/material.dart';
import '../services/mentorship_service.dart';

const _reportReasons = [
  'Spam or fake request',
  'Inappropriate message',
  'Fake profile',
  'Other',
];

void _snack(BuildContext context, String text) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

/// Confirm dialog + block. Returns true when the user was blocked.
Future<bool> blockUserFlow(
  BuildContext context,
  MentorshipService service,
  String otherUid,
  String otherName,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Block $otherName?'),
      content: const Text(
          'You will not see each other in the mentor list or in requests.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Block'),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return false;

  try {
    await service.blockUser(otherUid);
  } catch (e) {
    if (context.mounted) _snack(context, 'Could not block: $e');
    return false;
  }
  if (context.mounted) _snack(context, '$otherName blocked');
  return true;
}

/// Pick a reason and save the report.
Future<void> reportUserFlow(
  BuildContext context,
  MentorshipService service,
  String otherUid,
) async {
  final reason = await showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('Report user'),
      children: _reportReasons
          .map((r) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, r),
                child: Text(r),
              ))
          .toList(),
    ),
  );
  if (reason == null || !context.mounted) return;

  try {
    await service.reportUser(otherUid, reason);
    if (context.mounted) _snack(context, 'Report submitted');
  } catch (e) {
    if (context.mounted) _snack(context, 'Could not report: $e');
  }
}
