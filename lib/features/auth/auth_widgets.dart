import 'package:material_ui/material_ui.dart';

import '../../brand.dart';
import '../../ui.dart';
import 'auth_service.dart';

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
    return 'Enter a valid email';
  }
  return null;
}

/// For passwords being chosen. Signing in only asks for a non-empty one, so
/// that older, shorter passwords still work.
String? validateNewPassword(String? value) =>
    (value?.length ?? 0) < 8 ? 'Use at least 8 characters' : null;

/// The shared frame of the sign-in screens.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
    required this.children,
  });

  final String title;
  final String subtitle;

  /// Shown at the top in place of the logo.
  final IconData? icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: icon == null
                    ? const ExcludeSemantics(child: AppLogo(size: 60))
                    : IconBadge(icon!, size: 60),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: const TextStyle(color: appMuted, height: 1.45),
              ),
              const SizedBox(height: 28),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.isPassword = false,
    this.keyboardType,
    this.autofillHints,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final bool isPassword;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  late bool _hidden = widget.isPassword;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: widget.controller,
        validator: widget.validator,
        obscureText: _hidden,
        // Also while a password is visible, the keyboard must not learn it.
        enableSuggestions: !widget.isPassword,
        keyboardType: widget.keyboardType,
        autofillHints: widget.autofillHints,
        autocorrect: false,
        decoration: InputDecoration(
          labelText: widget.label,
          prefixIcon: Icon(
            widget.isPassword ? Icons.lock_outline : Icons.mail_outline,
          ),
          suffixIcon: widget.isPassword
              ? IconButton(
                  tooltip: _hidden ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _hidden = !_hidden),
                  icon: Icon(
                    _hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

/// A form with one main button. It shows progress while [onSubmit] runs and
/// the message if it fails.
class AuthForm extends StatefulWidget {
  const AuthForm({
    super.key,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
    this.footer = const [],
    this.googleSignIn,
    this.initialError,
  });

  final List<Widget> fields;
  final String submitLabel;
  final Future<void> Function() onSubmit;

  /// Links below the buttons.
  final List<Widget> footer;

  /// Shows a Google button when given.
  final Future<void> Function()? googleSignIn;

  final String? initialError;

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _formKey = GlobalKey<FormState>();
  late String? _error = widget.initialError;
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
    if (mounted) setState(() => _busy = false);
  }

  void _submit() {
    if (_formKey.currentState!.validate()) _run(widget.onSubmit);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...widget.fields,
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.submitLabel),
            ),
            if (widget.googleSignIn != null) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        'or',
                        style: TextStyle(color: appMuted, fontSize: 13),
                      ),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _run(widget.googleSignIn!),
                icon: const Icon(Icons.account_circle_outlined),
                label: const Text('Continue with Google'),
              ),
            ],
            const SizedBox(height: 12),
            ...widget.footer,
          ],
        ),
      ),
    );
  }
}
