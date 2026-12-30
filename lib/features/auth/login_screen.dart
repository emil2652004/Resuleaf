import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'auth_service.dart';
import 'auth_widgets.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();

    return AuthScaffold(
      title: 'Welcome back',
      subtitle: 'Sign in to continue.',
      children: [
        AuthForm(
          submitLabel: 'Sign in',
          onSubmit: () => auth.signIn(_email.text.trim(), _password.text),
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
              validator: (value) =>
                  (value ?? '').isEmpty ? 'Enter your password' : null,
              isPassword: true,
              autofillHints: const [AutofillHints.password],
            ),
          ],
          footer: [
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ForgotPasswordScreen(email: _email.text.trim()),
                ),
              ),
              child: const Text('Forgot password?'),
            ),
            TextButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const RegisterScreen()),
              ),
              child: const Text('New here? Create an account'),
            ),
          ],
        ),
      ],
    );
  }
}
