import 'package:mobile/features/auth/auth_service.dart';

/// Stands in for Supabase in tests.
class FakeAuthService extends AuthService {
  FakeAuthService({bool signedIn = false}) {
    if (signedIn) _user = _asha;
  }

  static const _asha = AppUser(id: 'asha', email: 'asha@example.com');

  AppUser? _user;

  /// Set to make the next actions fail with this message.
  String? failure;
  final List<String> calls = [];

  void _record(String call) {
    calls.add(call);
    if (failure != null) throw AuthFailure(failure!);
  }

  void openResetLink() {
    _user = _asha;
    needsNewPassword = true;
    notifyListeners();
  }

  @override
  AppUser? get user => _user;

  @override
  bool needsNewPassword = false;

  @override
  String? linkError;

  @override
  bool googleAvailable = false;

  @override
  Future<String?> accessToken() async => _user == null ? null : 'token';

  @override
  Future<void> signIn(String email, String password) async {
    _record('signIn $email');
    _user = _asha;
    notifyListeners();
  }

  @override
  Future<bool> register(String email, String password) async {
    _record('register $email');
    return true;
  }

  @override
  Future<void> signInWithGoogle() async => _record('google');

  @override
  Future<void> sendPasswordReset(String email) async => _record('reset $email');

  @override
  Future<void> setNewPassword(String password) async {
    _record('newPassword');
    needsNewPassword = false;
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _user = null;
    needsNewPassword = false;
    notifyListeners();
  }

  @override
  Future<void> deleteAccount() async => _record('deleteAccount');
}
