import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../brand.dart';
import '../ai/ai_prefs.dart';
import '../ai/ai_widgets.dart';
import '../resume_builder/resume_builder_screen.dart';

Future<void> openSettings(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
);

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _version = '${info.version} (${info.buildNumber})');
    } catch (_) {
      // The row stays without a number.
    }
  }

  Future<void> _setAi(bool allow) async {
    if (allow) {
      await confirmAiNotice(context);
    } else {
      await context.read<AiPrefs>().withdrawNotice();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        backgroundColor: appBackground,
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _group('AI and privacy', [
              SwitchListTile(
                value: context.watch<AiPrefs>().noticeAcceptedNow,
                onChanged: _setAi,
                title: const Text('Allow AI features'),
                subtitle: const Text(
                  'When off, the app asks again before it sends anything to '
                  'the AI.',
                  style: TextStyle(color: appMuted),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Text(
                  aiPrivacyNotice,
                  style: TextStyle(color: appMuted, fontSize: 13, height: 1.4),
                ),
              ),
            ]),
            _group('About', [
              ListTile(
                title: const Text('Version'),
                trailing: Text(
                  _version,
                  style: const TextStyle(color: appMuted, fontSize: 14),
                ),
              ),
              ListTile(
                title: const Text('Open-source licences'),
                trailing: const Icon(Icons.chevron_right, color: appMuted),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: appName,
                  applicationVersion: _version,
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _group(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 10),
        Material(
          color: appSurface,
          borderRadius: BorderRadius.circular(17),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ],
    ),
  );
}
