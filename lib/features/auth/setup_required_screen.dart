import 'package:material_ui/material_ui.dart';

import 'auth_widgets.dart';

/// Shown when the app was built without the Supabase settings.
class SetupRequiredScreen extends StatelessWidget {
  const SetupRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AuthScaffold(
      title: 'Sign-in is not set up',
      icon: Icons.build_outlined,
      subtitle:
          'Copy config/supabase.example.json to config/supabase.json, fill it '
          'in, and run with '
          '--dart-define-from-file=config/supabase.json. '
          'See supabase/README.md.',
      children: [],
    );
  }
}
