import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/mentor.dart';
import '../models/mentorship_request.dart';

class MentorshipService {
  final _db = FirebaseFirestore.instance;

  // Only the logged in user. The route guard does not allow this screen without login.
  String get uid => FirebaseAuth.instance.currentUser!.uid;

  // University of the user, taken from their email (part after "@")
  String get emailDomain =>
      (FirebaseAuth.instance.currentUser!.email ?? '').toLowerCase().split('@').last;

  // Only seniors from the same university are shown
  Stream<List<Mentor>> seniors() {
    return _db
        .collection('users')
        .where('isSenior', isEqualTo: true)
        .where('emailDomain', isEqualTo: emailDomain)
        .snapshots()
        .map((s) => s.docs.map((d) => Mentor.fromMap(d.id, d.data())).toList());
  }

  Future<void> sendRequest({
    required Mentor mentor,
    required String subject,
    required String message,
  }) async {
    final me = await _db.collection('users').doc(uid).get();
    final fromName = (me.data()?['name'] as String?) ?? 'Student';
    await _db.collection('mentorship_requests').add({
      'fromUid': uid,
      'toUid': mentor.uid,
      'fromName': fromName,
      'subject': subject,
      'message': message,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<MentorshipRequest>> _requests(String field) {
    return _db
        .collection('mentorship_requests')
        .where(field, isEqualTo: uid)
        .snapshots()
        .map((s) {
      final list = s.docs.map(MentorshipRequest.fromDoc).toList();
      list.sort((a, b) => (b.createdAt ?? DateTime.now())
          .compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  Stream<List<MentorshipRequest>> received() => _requests('toUid');

  Stream<List<MentorshipRequest>> sent() => _requests('fromUid');

  Future<void> updateStatus(String requestId, String status) {
    return _db
        .collection('mentorship_requests')
        .doc(requestId)
        .update({'status': status});
  }

  Future<String> nameOf(String userId) async {
    final doc = await _db.collection('users').doc(userId).get();
    return (doc.data()?['name'] as String?) ?? 'Mentor';
  }
}