import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

// The rest of the app stays locked until the user clicks the email link.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _service = AuthService();
  bool _loading = false;

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _checkVerified() async {
    setState(() => _loading = true);
    try {
      final verified = await _service.checkVerified();
      // Once verified, AuthGuard opens Home by itself
      if (!verified) _showMessage('Your email is not verified yet.');
    } catch (_) {
      _showMessage('Could not check. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _loading = true);
    try {
      await _service.resendVerification();
      _showMessage('Verification email sent again.');
    } on FirebaseAuthException catch (e) {
      _showMessage(AuthService.messageFor(e));
    } catch (_) {
      _showMessage('Could not send the email. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    final isUniversity = AuthService.isUniversityEmail(email);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify your email'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.mark_email_unread_outlined, size: 72),
            const SizedBox(height: 16),
            if (isUniversity) ...[
              Text(
                'We sent a verification link to $email.\n\n'
                'Open the link in your email, then tap the button below.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _loading ? null : _checkVerified,
                  child: const Text('I have verified'),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _loading ? null : _resend,
                child: const Text('Resend email'),
              ),
            ] else
              // Old accounts that were made without a university email
              const Text(
                'This account does not use a university email.\n\n'
                'Please log out and register with your university '
                'email (ending in .edu.pk).',
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _loading ? null : _service.logout,
              child: const Text('Log out'),
            ),
          ],
        ),
      ),
    );
  }
}
