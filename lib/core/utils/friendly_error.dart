import 'package:firebase_core/firebase_core.dart';

/// Turns an error into a short message a student can understand.
String friendlyError(Object? error, {String action = 'load this'}) {
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'You do not have permission to $action. '
            'Make sure your email is verified, then try again.';
      case 'unavailable':
      case 'network-request-failed':
        return 'No internet connection. Please check it and try again.';
      case 'failed-precondition':
        return 'The database is still getting ready. Please try again in a few minutes.';
      case 'not-found':
        return 'This item no longer exists.';
    }
  }
  return 'Could not $action. Please try again.';
}
