import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../brand.dart';
import '../../ui.dart';
import 'auth_service.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final linkError = context.watch<AuthService>().linkError;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.35),
            radius: 0.95,
            colors: [Color(0xFF20245A), appBackground],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            // Fills the screen, and scrolls when text is large.
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 48,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: AppLogo(size: 132)),
                    const SizedBox(height: 22),
                    const Text(
                      appName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Build a resume that gets you noticed.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: appMuted, fontSize: 15),
                    ),
                    const SizedBox(height: 48),
                    if (linkError != null) ...[
                      Text(
                        linkError,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    AppButton(
                      label: 'Get started',
                      onPressed: () => _open(context, const RegisterScreen()),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => _open(context, const LoginScreen()),
                      child: const Text('I already have an account'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
