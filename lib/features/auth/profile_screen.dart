import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../ui.dart';
import '../billing/billing_service.dart';
import '../billing/pro_screen.dart';
import '../resumes/resume_list_notifier.dart';
import '../settings/settings_screen.dart';
import 'auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _busy = false;

  Future<void> _deleteAccount() async {
    final auth = context.read<AuthService>();
    final resumes = context.read<ResumeListNotifier>();
    final messenger = ScaffoldMessenger.of(context);
    final isPro = context.read<BillingService>().isPro;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete account?'),
        content: Text(
          'This permanently deletes your account and its resumes, both online '
          'and on this device. It cannot be undone.'
          '${isPro ? '\n\nThis does not cancel your Pro subscription. Cancel it in Google Play first.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      // The server first: if it refuses, nothing on the device is lost.
      await auth.deleteAccount();
    } on AuthFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      if (mounted) setState(() => _busy = false);
      return;
    }
    try {
      await resumes.deleteAll();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Some resumes could not be removed from this device.'),
        ),
      );
    }
    await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final billing = context.watch<BillingService>();

    final email = auth.user?.email ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const PageHeading('Profile', subtitle: 'Your account and plan.'),
        const SizedBox(height: 20),
        AppTile(
          leading: ExcludeSemantics(child: _avatar(email)),
          title: email,
          subtitle: 'Signed in',
        ),
        if (billing.available) ...[
          const SizedBox(height: 12),
          AppTile(
            onTap: () => openPro(context),
            leading: const IconBadge(
              Icons.workspace_premium,
              color: appAmber,
              size: 46,
            ),
            title: billing.isPro ? 'Pro plan' : 'Free plan',
            subtitle: billing.isPro ? 'Manage your plan' : 'See what Pro adds',
          ),
        ],
        const SizedBox(height: 12),
        AppTile(
          onTap: () => openSettings(context),
          leading: const IconBadge(Icons.settings_outlined, size: 46),
          title: 'Settings',
          subtitle: 'Privacy and app information',
        ),
        const SizedBox(height: 28),
        OutlinedButton.icon(
          onPressed: _busy ? null : auth.signOut,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: _busy ? null : _deleteAccount,
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          icon: const Icon(Icons.delete_forever_outlined),
          label: Text(_busy ? 'Deleting…' : 'Delete account'),
        ),
      ],
    );
  }

  /// The first letter of the email address.
  Widget _avatar(String email) => Container(
    width: 46,
    height: 46,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      gradient: appGradient,
    ),
    child: Text(
      email.isEmpty ? '' : email[0].toUpperCase(),
      textScaler: TextScaler.noScaling,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}
