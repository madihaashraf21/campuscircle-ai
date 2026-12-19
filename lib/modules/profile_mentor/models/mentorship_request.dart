import 'package:cloud_firestore/cloud_firestore.dart';

class MentorshipRequest {
  final String id;
  final String fromUid;
  final String toUid;
  final String fromName;
  final String subject;
  final String topic;
  final String message;
  final String status;
  final DateTime? createdAt;

  const MentorshipRequest({
    required this.id,
    required this.fromUid,
    required this.toUid,
    required this.fromName,
    required this.subject,
    this.topic = '',
    required this.message,
    required this.status,
    this.createdAt,
  });

  factory MentorshipRequest.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();
    return MentorshipRequest(
      id: doc.id,
      fromUid: d['fromUid'] ?? '',
      toUid: d['toUid'] ?? '',
      fromName: d['fromName'] ?? 'Student',
      subject: d['subject'] ?? '',
      // older requests were saved without a topic
      topic: d['topic'] ?? '',
      message: d['message'] ?? '',
      status: d['status'] ?? 'pending',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
