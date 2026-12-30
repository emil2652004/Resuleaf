import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'auth_service.dart';
import 'auth_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.email = ''});

  final String email;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();

    if (_sent) {
      return AuthScaffold(
        title: 'Check your email',
        icon: Icons.mark_email_unread_outlined,
        // Worded so that it does not reveal which emails have accounts.
        subtitle:
            'If ${_email.text.trim()} has an account, a reset link is on its '
            'way. Open it on this phone.',
        children: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back'),
          ),
        ],
      );
    }

    return AuthScaffold(
      title: 'Reset password',
      subtitle: 'We will email you a link to choose a new one.',
      children: [
        AuthForm(
          submitLabel: 'Send reset link',
          onSubmit: () async {
            await auth.sendPasswordReset(_email.text.trim());
            if (mounted) setState(() => _sent = true);
          },
          fields: [
            AuthField(
              controller: _email,
              label: 'Email',
              validator: validateEmail,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
            ),
          ],
        ),
      ],
    );
  }
}
