import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileService {
  // Only the logged in user. The route guard does not allow this screen without login.
  String get uid => FirebaseAuth.instance.currentUser!.uid;

  // University of the user, taken from their email (part after "@")
  String get emailDomain =>
      (FirebaseAuth.instance.currentUser!.email ?? '').toLowerCase().split('@').last;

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
    required bool hideFromMentors,
  }) async {
    // Only Semester 5+ students can be seniors (also checked here)
    final senior = isSenior && semester >= 5;
    // Also change the login name, so Home and new resources show the new name
    await FirebaseAuth.instance.currentUser?.updateDisplayName(name);
    await _doc.set({
      'name': name,
      'university': university,
      'department': department,
      'semester': semester,
      'subjects': subjects,
      'skills': skills,
      'isSenior': senior,
      'hideFromMentors': senior && hideFromMentors,
      // Saved again here so older accounts also get it
      'emailDomain': emailDomain,
    }, SetOptions(merge: true));
  }
}
