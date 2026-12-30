import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../billing/billing_service.dart';
import '../billing/pro_screen.dart';
import '../resume_builder/resume_builder_screen.dart';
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
        backgroundColor: appSurface,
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        const Text(
          'Profile',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        Card(
          color: appSurface,
          child: ListTile(
            leading: const Icon(Icons.person_outline, color: appBlue),
            title: Text(auth.user?.email ?? ''),
            subtitle: const Text(
              'Signed in',
              style: TextStyle(color: appMuted),
            ),
          ),
        ),
        if (billing.available) ...[
          const SizedBox(height: 8),
          Card(
            color: appSurface,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: () => openPro(context),
              leading: const Icon(Icons.workspace_premium, color: appBlue),
              title: Text(billing.isPro ? 'Pro plan' : 'Free plan'),
              subtitle: Text(
                billing.isPro ? 'Manage your plan' : 'See what Pro adds',
                style: const TextStyle(color: appMuted),
              ),
              trailing: const Icon(Icons.chevron_right, color: appMuted),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Card(
          color: appSurface,
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            onTap: () => openSettings(context),
            leading: const Icon(Icons.settings_outlined, color: appBlue),
            title: const Text('Settings'),
            trailing: const Icon(Icons.chevron_right, color: appMuted),
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: _busy ? null : auth.signOut,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
        const SizedBox(height: 12),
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
}
