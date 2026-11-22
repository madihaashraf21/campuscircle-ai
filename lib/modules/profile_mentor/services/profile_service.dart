import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileService {
  // Login na ho to testing ke liye ye fake id use hogi.
  static const String _devUid = 'dev-test-user';

  String get uid => FirebaseAuth.instance.currentUser?.uid ?? _devUid;

  DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  Future<Map<String, dynamic>?> load() async {
    final snapshot = await _doc.get();
    return snapshot.data();
  }

  Future<void> save({
    required String name,
    required String university,
    required String department,
    required int semester,
    required List<String> subjects,
    required List<String> skills,
    required bool isSenior,
  }) {
    return _doc.set({
      'name': name,
      'university': university,
      'department': department,
      'semester': semester,
      'subjects': subjects,
      'skills': skills,
      'isSenior': isSenior,
    }, SetOptions(merge: true));
  }
}