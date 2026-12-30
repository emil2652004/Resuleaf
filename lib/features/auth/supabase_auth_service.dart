import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'auth_service.dart';

class SupabaseAuthService extends AuthService {
  /// Create this right after `Supabase.initialize`, so that a reset link which
  /// started the app is not missed.
  SupabaseAuthService(this._client) {
    _subscription = _client.auth.onAuthStateChange.listen(
      _onState,
      onError: _onError,
    );
  }

  final SupabaseClient _client;
  late final StreamSubscription<AuthState> _subscription;

  bool _needsNewPassword = false;
  String? _linkError;
  Future<void>? _googleReady;

  @override
  AppUser? get user {
    final user = _client.auth.currentUser;
    return user == null ? null : AppUser(id: user.id, email: user.email ?? '');
  }

  @override
  bool get needsNewPassword => _needsNewPassword;

  @override
  String? get linkError => _linkError;

  @override
  bool get googleAvailable => googleWebClientId.isNotEmpty;

  @override
  Future<String?> accessToken() => _guard(() async {
    final session = _client.auth.currentSession;
    if (session == null || !session.isExpired) return session?.accessToken;
    return (await _client.auth.refreshSession()).session?.accessToken;
  });

  void _onState(AuthState state) {
    if (state.event == AuthChangeEvent.passwordRecovery) {
      _needsNewPassword = true;
    } else if (state.event == AuthChangeEvent.signedOut) {
      _needsNewPassword = false;
    }
    if (state.session != null) _linkError = null;
    notifyListeners();
  }

  void _onError(Object error, StackTrace stackTrace) {
    // Being offline while the session refreshes is not the user's problem.
    if (error is AuthRetryableFetchException || user != null) return;
    _linkError =
        'That link did not work. It may have expired, or it was opened on a '
        'different device. Please request a new one.';
    notifyListeners();
  }

  @override
  Future<void> signIn(String email, String password) => _guard(
    () => _client.auth.signInWithPassword(email: email, password: password),
  );

  @override
  Future<bool> register(String email, String password) => _guard(() async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: authRedirectUrl,
    );
    return response.session == null;
  });

  @override
  Future<void> signInWithGoogle() => _guard(() async {
    final google = GoogleSignIn.instance;
    await (_googleReady ??= google.initialize(
      serverClientId: googleWebClientId,
    ));
    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw const AuthFailure('Google did not return a sign-in token.');
    }
    await _client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
    );
  });

  @override
  Future<void> sendPasswordReset(String email) => _guard(
    () =>
        _client.auth.resetPasswordForEmail(email, redirectTo: authRedirectUrl),
  );

  @override
  Future<void> setNewPassword(String password) => _guard(() async {
    await _client.auth.updateUser(UserAttributes(password: password));
    _needsNewPassword = false;
    notifyListeners();
  });

  @override
  Future<void> signOut() async {
    try {
      // So that the next Google sign-in asks which account to use.
      if (_googleReady != null) await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Signing out of the app matters more.
    }
    try {
      await _client.auth.signOut();
    } catch (_) {
      // The session on this device is removed before the server is told.
    }
  }

  /// Calls the function in supabase/delete_account.sql.
  @override
  Future<void> deleteAccount() =>
      _guard(() => _client.rpc<void>('delete_account'));

  Future<T> _guard<T>(Future<T> Function() action) async {
    _linkError = null;
    try {
      return await action();
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(describeAuthError(e));
    } on GoogleSignInException catch (e) {
      throw AuthFailure(
        e.code == GoogleSignInExceptionCode.canceled
            ? 'Google sign-in was cancelled.'
            : 'Google sign-in failed (${e.code.name}).',
      );
    } on PostgrestException {
      throw const AuthFailure('The server could not do that. Try again later.');
    } catch (_) {
      throw const AuthFailure(_offline);
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

const _offline = 'Could not reach the server. Check your connection.';

String describeAuthError(AuthException error) {
  if (error is AuthRetryableFetchException) return _offline;
  return switch (error.code) {
    'invalid_credentials' => 'Wrong email or password.',
    'email_not_confirmed' =>
      'Confirm your email first. Check your inbox for the link.',
    'user_already_exists' ||
    'email_exists' => 'An account with this email already exists.',
    'weak_password' => 'That password is too weak. Try a longer one.',
    'same_password' => 'Choose a password you have not used before.',
    'over_email_send_rate_limit' || 'over_request_rate_limit' =>
      'Too many attempts. Wait a few minutes and try again.',
    _ => error.message,
  };
}
