import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/mentor.dart';
import '../models/mentorship_request.dart';

/// Validation errors that are shown directly to the user.
class MentorshipException implements Exception {
  final String message;
  const MentorshipException(this.message);

  @override
  String toString() => message;
}

class MentorshipService {
  static const int maxMessageLength = 200;
  static const int maxTopicLength = 60;
  static const int maxPendingRequests = 3;

  final _db = FirebaseFirestore.instance;

  // Only the logged in user. The route guard does not allow this screen without login.
  String get uid => FirebaseAuth.instance.currentUser!.uid;

  // University of the user, taken from their email (part after "@")
  String get emailDomain => (FirebaseAuth.instance.currentUser!.email ?? '')
      .toLowerCase()
      .split('@')
      .last;

  // ---------------------------------------------------------------
  // 1) Smart Match Score (total 100)
  //    Department same: 40 | Semester gap +2..+4: 30 | Common subjects: 30
  // ---------------------------------------------------------------
  static int matchScore({
    required String myDepartment,
    required int mySemester,
    required List<String> mySubjects,
    required Mentor mentor,
  }) {
    var score = 0;

    final dept = myDepartment.trim().toLowerCase();
    if (dept.isNotEmpty && dept == mentor.department.trim().toLowerCase()) {
      score += 40;
    }

    final gap = mentor.semester - mySemester;
    if (gap >= 2 && gap <= 4) {
      score += 30;
    } else if (gap >= 1) {
      score += 15; // senior is too far ahead (or only 1 semester ahead)
    }

    final mine = mySubjects
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toSet();
    if (mine.isNotEmpty) {
      final theirs = mentor.subjects.map((s) => s.trim().toLowerCase()).toSet();
      final common = mine.intersection(theirs).length;
      score += (30 * common / mine.length).round();
    }

    return score.clamp(0, 100);
  }

  // Only seniors from the same university are shown.
  // Hidden and blocked users are removed, a match score is added, best match first.
  Stream<List<Mentor>> seniors() {
    return _db
        .collection('users')
        .where('isSenior', isEqualTo: true)
        .where('emailDomain', isEqualTo: emailDomain)
        .snapshots()
        .asyncMap((snap) async {
          final blocked = await blockedUids();
          final meDoc = await _db.collection('users').doc(uid).get();
          final me = meDoc.data() ?? {};
          final myDept = (me['department'] as String?) ?? '';
          final mySem = (me['semester'] as num?)?.toInt() ?? 1;
          final mySubjects = List<String>.from(me['subjects'] ?? []);

          final list = snap.docs
              .map((d) => Mentor.fromMap(d.id, d.data()))
              .where(
                (m) => m.uid != uid && !m.hidden && !blocked.contains(m.uid),
              )
              .map(
                (m) => m.withScore(
                  matchScore(
                    myDepartment: myDept,
                    mySemester: mySem,
                    mySubjects: mySubjects,
                    mentor: m,
                  ),
                ),
              )
              .toList();

          list.sort((a, b) {
            final byScore = b.matchScore.compareTo(a.matchScore);
            return byScore != 0 ? byScore : a.name.compareTo(b.name);
          });
          return list;
        });
  }

  // ---------------------------------------------------------------
  // 2) Request validation
  // ---------------------------------------------------------------
  // All requests I sent that are still waiting for an answer
  Future<List<Map<String, dynamic>>> _myPendingRequests() async {
    final snap = await _db
        .collection('mentorship_requests')
        .where('fromUid', isEqualTo: uid)
        .get();
    return snap.docs
        .map((d) => d.data())
        .where((data) => data['status'] == 'pending')
        .toList();
  }

  Future<bool> hasPendingRequest(String mentorUid) async {
    final pending = await _myPendingRequests();
    return pending.any((data) => data['toUid'] == mentorUid);
  }

  Future<void> sendRequest({
    required Mentor mentor,
    required String subject,
    required String topic,
    required String message,
  }) async {
    final text = message.trim();
    final topicText = topic.trim();
    if (topicText.isEmpty) {
      throw const MentorshipException(
        'Please write the topic you need help with',
      );
    }
    if (topicText.length > maxTopicLength) {
      throw const MentorshipException(
        'Topic must be $maxTopicLength characters or less',
      );
    }
    if (text.isEmpty) {
      throw const MentorshipException('Please write a short message');
    }
    if (text.length > maxMessageLength) {
      throw const MentorshipException(
        'Message must be $maxMessageLength characters or less',
      );
    }
    if ((await blockedUids()).contains(mentor.uid)) {
      throw const MentorshipException('You cannot send a request to this user');
    }
    final pending = await _myPendingRequests();
    if (pending.any((data) => data['toUid'] == mentor.uid)) {
      throw const MentorshipException(
        'You already have a pending request to this mentor',
      );
    }
    if (pending.length >= maxPendingRequests) {
      throw const MentorshipException(
        'You can have only $maxPendingRequests pending requests. '
        'Wait for a reply before sending more.',
      );
    }

    final me = await _db.collection('users').doc(uid).get();
    final fromName = (me.data()?['name'] as String?) ?? 'Student';
    await _db.collection('mentorship_requests').add({
      'fromUid': uid,
      'toUid': mentor.uid,
      'fromName': fromName,
      'subject': subject,
      'topic': topicText,
      'message': text,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------------------------------------------------------
  // 4) Block / Report
  // ---------------------------------------------------------------
  // Users I blocked + users who blocked me.
  Future<Set<String>> blockedUids() async {
    final iBlocked = await _db
        .collection('blocks')
        .where('blockerUid', isEqualTo: uid)
        .get();
    final blockedMe = await _db
        .collection('blocks')
        .where('blockedUid', isEqualTo: uid)
        .get();
    return {
      ...iBlocked.docs.map((d) => (d.data()['blockedUid'] ?? '').toString()),
      ...blockedMe.docs.map((d) => (d.data()['blockerUid'] ?? '').toString()),
    }..remove('');
  }

  Future<void> blockUser(String otherUid) {
    return _db.collection('blocks').doc('${uid}_$otherUid').set({
      'blockerUid': uid,
      'blockedUid': otherUid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Only the users I blocked (the rules let only the blocker unblock)
  Future<List<({String uid, String name})>> usersIBlocked() async {
    final snap = await _db
        .collection('blocks')
        .where('blockerUid', isEqualTo: uid)
        .get();
    final list = <({String uid, String name})>[];
    for (final doc in snap.docs) {
      final otherUid = (doc.data()['blockedUid'] ?? '').toString();
      if (otherUid.isEmpty) continue;
      var name = 'Student';
      try {
        name = await nameOf(otherUid);
      } catch (_) {
        // The account may be deleted, keep the default name
      }
      list.add((uid: otherUid, name: name));
    }
    return list;
  }

  Future<void> unblockUser(String otherUid) {
    return _db.collection('blocks').doc('${uid}_$otherUid').delete();
  }

  Future<void> reportUser(String otherUid, String reason) {
    return _db.collection('reports').add({
      'reporterUid': uid,
      'reportedUid': otherUid,
      'reason': reason,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------------------------------------------------------
  // Requests (blocked users filtered out)
  // ---------------------------------------------------------------
  Stream<List<MentorshipRequest>> _requests(String field) {
    return _db
        .collection('mentorship_requests')
        .where(field, isEqualTo: uid)
        .snapshots()
        .asyncMap((s) async {
          final blocked = await blockedUids();
          final list = s.docs
              .map(MentorshipRequest.fromDoc)
              .where(
                (r) =>
                    !blocked.contains(field == 'toUid' ? r.fromUid : r.toUid),
              )
              .toList();
          list.sort(
            (a, b) => (b.createdAt ?? DateTime.now()).compareTo(
              a.createdAt ?? DateTime.now(),
            ),
          );
          return list;
        });
  }

  Stream<List<MentorshipRequest>> received() => _requests('toUid');

  Stream<List<MentorshipRequest>> sent() => _requests('fromUid');

  // When the mentor accepts, their university email is added to the request,
  // so only this student can contact them. Rejecting adds nothing.
  Future<void> updateStatus(String requestId, String status) {
    final email = FirebaseAuth.instance.currentUser?.email;
    return _db.collection('mentorship_requests').doc(requestId).update({
      'status': status,
      if (status == 'accepted' && email != null) 'mentorEmail': email,
    });
  }

  // The student can take back a request that is still pending
  Future<void> cancelRequest(String requestId) {
    return _db.collection('mentorship_requests').doc(requestId).delete();
  }

  Future<String> nameOf(String userId) async {
    final doc = await _db.collection('users').doc(userId).get();
    return (doc.data()?['name'] as String?) ?? 'Mentor';
  }
}
