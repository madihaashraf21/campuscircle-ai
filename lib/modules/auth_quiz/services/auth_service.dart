import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
    await user.sendEmailVerification();
    // Sign out so the user has to verify the email and then log in
    await _auth.signOut();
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

  Future<void> logout() => _auth.signOut();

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