import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../modules/auth_quiz/screens/login_screen.dart';
import '../modules/auth_quiz/screens/verify_email_screen.dart';
import '../modules/auth_quiz/services/auth_service.dart';

class AuthGuard extends StatelessWidget {
  final Widget child;
  const AuthGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // userChanges() also updates when the email gets verified
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final user = snapshot.data;
        if (user == null) return const LoginScreen();

        // No university email or link not clicked: keep the app locked
        final allowed = AuthService.isUniversityEmail(user.email ?? '') &&
            user.emailVerified;
        if (!allowed) return const VerifyEmailScreen();

        return child;
      },
    );
  }
}
