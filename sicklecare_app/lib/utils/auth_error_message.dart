import 'package:firebase_auth/firebase_auth.dart';

import '../l10n/strings.dart';

/// Turns authentication and connection failures into safe, actionable copy.
///
/// Provider messages can be technical, inconsistent across platforms, and in a
/// language that does not match the person’s chosen app language. The UI keeps
/// those details out of the presentation layer while preserving a useful next
/// step for the person using the app.
String userFriendlyAuthError(
  Object error,
  L10n l, {
  required String fallback,
}) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return l.validEmail;
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return l.invalidSignInCredentials;
      case 'user-disabled':
        return l.accountDisabled;
      case 'too-many-requests':
        return l.tooManyAuthAttempts;
      case 'email-already-in-use':
        return l.accountAlreadyExists;
      case 'weak-password':
        return l.chooseStrongerPassword;
      case 'operation-not-allowed':
        return l.authServiceUnavailable;
      case 'requires-recent-login':
        return l.reauthNeeded;
      case 'network-request-failed':
        return l.networkError;
    }
  }

  final message = error.toString().toLowerCase();
  if (_looksLikeNetworkFailure(message)) return l.networkError;
  return fallback;
}

bool _looksLikeNetworkFailure(String message) {
  const markers = [
    'socketexception',
    'failed to connect',
    'connection reset',
    'network',
    'clientexception',
    'timeout',
    'unavailable',
  ];
  return markers.any(message.contains);
}
