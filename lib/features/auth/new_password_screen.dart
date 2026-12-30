import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'auth_service.dart';
import 'auth_widgets.dart';

/// Shown after a password reset link is opened.
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();

    return AuthScaffold(
      title: 'Choose a new password',
      icon: Icons.lock_reset,
      subtitle: auth.user?.email ?? '',
      children: [
        AuthForm(
          submitLabel: 'Save password',
          onSubmit: () => auth.setNewPassword(_password.text),
          fields: [
            AuthField(
              controller: _password,
              label: 'New password',
              validator: validateNewPassword,
              isPassword: true,
              autofillHints: const [AutofillHints.newPassword],
            ),
          ],
          footer: [
            TextButton(onPressed: auth.signOut, child: const Text('Cancel')),
          ],
        ),
      ],
    );
  }
}
