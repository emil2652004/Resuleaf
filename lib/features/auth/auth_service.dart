import 'package:flutter/foundation.dart';

class AppUser {
  const AppUser({required this.id, required this.email});

  final String id;
  final String email;
}

/// A failed sign-in action, with a message that can be shown to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Accounts. Listeners hear about every change of signed-in state.
///
/// The actions throw [AuthFailure].
abstract class AuthService extends ChangeNotifier {
  /// The signed-in user, or null.
  AppUser? get user;

  /// True after a password reset link was opened, until a password is set.
  bool get needsNewPassword;

  /// Why an email link did not work, if the last one did not.
  String? get linkError;

  bool get googleAvailable;

  /// Proves to the backend who is calling. Null when signed out.
  Future<String?> accessToken();

  Future<void> signIn(String email, String password);

  /// Returns true if the email must be confirmed before signing in.
  Future<bool> register(String email, String password);

  Future<void> signInWithGoogle();

  Future<void> sendPasswordReset(String email);

  Future<void> setNewPassword(String password);

  Future<void> signOut();

  /// Removes the account on the server. The caller signs out afterwards.
  Future<void> deleteAccount();
}
