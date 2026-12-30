import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'auth_service.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  /// Set once a confirmation email is on its way.
  String? _sentTo;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _register(AuthService auth) async {
    final email = _email.text.trim();
    final mustConfirm = await auth.register(email, _password.text);
    // Otherwise the user is signed in and this screen is already gone.
    if (mustConfirm && mounted) setState(() => _sentTo = email);
  }

  void _openLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();

    if (_sentTo != null) {
      return AuthScaffold(
        title: 'Check your email',
        icon: Icons.mark_email_unread_outlined,
        subtitle:
            'We sent a link to $_sentTo. Open it on this phone to confirm '
            'your account. If you already have an account, sign in instead.',
        children: [
          FilledButton(onPressed: _openLogin, child: const Text('Sign in')),
        ],
      );
    }

    return AuthScaffold(
      title: 'Create your account',
      subtitle: 'It only takes a minute.',
      children: [
        AuthForm(
          submitLabel: 'Create account',
          onSubmit: () => _register(auth),
          googleSignIn: auth.googleAvailable ? auth.signInWithGoogle : null,
          fields: [
            AuthField(
              controller: _email,
              label: 'Email',
              validator: validateEmail,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
            ),
            AuthField(
              controller: _password,
              label: 'Password',
              validator: validateNewPassword,
              isPassword: true,
              autofillHints: const [AutofillHints.newPassword],
            ),
            AuthField(
              controller: _confirm,
              label: 'Confirm password',
              validator: (value) =>
                  value != _password.text ? 'Passwords do not match' : null,
              isPassword: true,
            ),
          ],
          footer: [
            TextButton(
              onPressed: _openLogin,
              child: const Text('I already have an account'),
            ),
          ],
        ),
      ],
    );
  }
}
