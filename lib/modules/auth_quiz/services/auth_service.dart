import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/database/app_database.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Any Pakistani university email (ending in .edu.pk) can register,
  // for example ali@students.au.edu.pk, ali@aumc.edu.pk, ali@uol.edu.pk
  static bool isUniversityEmail(String email) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.edu\.pk$')
          .hasMatch(email.trim().toLowerCase());

  // The part after "@" tells us which university the user belongs to
  static String domainOf(String email) =>
      email.trim().toLowerCase().split('@').last;

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String university,
    required int semester,
  }) async {
    if (!isUniversityEmail(email)) {
      throw FirebaseAuthException(code: 'not-university-email');
    }
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = cred.user!;
    await user.updateDisplayName(name);
    await _db.collection('users').doc(user.uid).set({
      'name': name,
      'university': university,
      'department': '',
      'semester': semester,
      'subjects': <String>[],
      'skills': <String>[],
      'isSenior': false,
      'emailDomain': domainOf(email),
    });
    // Send the verification link to the user's email
    // The user stays logged in, but AuthGuard keeps the app locked until verified
    await user.sendEmailVerification();
  }

  Future<void> resendVerification() async {
    await _auth.currentUser!.sendEmailVerification();
  }

  // Reload the user from Firebase and check if the link was clicked
  Future<bool> checkVerified() async {
    await _auth.currentUser!.reload();
    final user = _auth.currentUser!;
    if (user.emailVerified) {
      // Get a fresh token so the Firestore rules also see the verified email
      await user.getIdToken(true);
    }
    return user.emailVerified;
  }

  Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // Quiz history, summaries and bookmarks are saved on this phone without a
  // user id, so they are cleared on logout. The next user starts fresh.
  Future<void> logout() async {
    await _clearPhoneData();
    await _auth.signOut();
  }

  // SQLite does not run on the web, so there is nothing to clear there
  Future<void> _clearPhoneData() async {
    try {
      await AppDatabase.instance.clearAll();
    } catch (_) {
      // Nothing saved on this device
    }
  }

  // Deletes the account and all of the user's data.
  // Firebase asks for the password again before an account can be deleted.
  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser!;
    final credential = EmailAuthProvider.credential(
      email: user.email!,
      password: password,
    );
    await user.reauthenticateWithCredential(credential);

    // Mentorship requests the user sent or received, and the users they blocked
    final requests = _db.collection('mentorship_requests');
    final sent = await requests.where('fromUid', isEqualTo: user.uid).get();
    final received = await requests.where('toUid', isEqualTo: user.uid).get();
    final blocks = await _db
        .collection('blocks')
        .where('blockerUid', isEqualTo: user.uid)
        .get();
    // Resources the user shared. The rules only allow reading our own
    // university, so the query needs emailDomain too.
    final resources = await _db
        .collection('resources')
        .where('emailDomain', isEqualTo: domainOf(user.email!))
        .where('authorUid', isEqualTo: user.uid)
        .get();

    // One batch, so the data is deleted all together (a batch holds up to 500)
    final docs = [
      ...sent.docs,
      ...received.docs,
      ...blocks.docs,
      ...resources.docs,
    ];
    for (var i = 0; i < docs.length; i += 450) {
      final batch = _db.batch();
      for (final doc in docs.skip(i).take(450)) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    await _db.collection('users').doc(user.uid).delete();
    await _clearPhoneData();
    await user.delete();
  }

  static String messageFor(FirebaseAuthException e) {
    switch (e.code) {
      case 'not-university-email':
        return 'Use your university email (ending in .edu.pk).';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password. New here? Register first.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection.';
      default:
        return e.message ?? 'Something went wrong. Please try again.';
    }
  }
}
