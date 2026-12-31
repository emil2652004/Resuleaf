import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../brand.dart';
import '../../ui.dart';

import '../resume_builder/resume_model.dart';
import '../resumes/resume_list_notifier.dart';
import '../splash/splash_screen.dart';
import 'billing_service.dart';

/// [reason] says why the user is seeing this, if they did not ask for it.
Future<void> openPro(BuildContext context, {String? reason}) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => ProScreen(reason: reason)),
);

/// Whether the plan has room for one more resume. If not, this offers Pro and
/// returns true only if the user got it.
Future<bool> ensureRoomForResume(BuildContext context) async {
  final billing = context.read<BillingService>();
  final count = context.read<ResumeListNotifier>().resumes.length;
  if (count < freeResumeLimit || !await billing.limitsApply()) return true;
  if (!context.mounted) return false;
  await openPro(
    context,
    reason:
        'The free plan has room for $freeResumeLimit resumes. You can still '
        'edit, share and delete the ones you have.',
  );
  return billing.isPro;
}

/// How the plans on offer are charged. Names them if they are not all alike.
String paymentTerms(List<PlanOption> options) {
  const cancel = 'You can cancel at any time in Google Play.';
  const once = 'One payment. It does not renew.';
  String names(bool renews) => [
    for (final option in options)
      if (option.renews == renews) option.name,
  ].join(' and ');

  final renewing = names(true), single = names(false);
  if (renewing.isEmpty) return once;
  if (single.isEmpty) {
    return 'Renews automatically at this price until you cancel. $cancel';
  }
  return '$renewing: renews automatically at the price shown until you '
      'cancel. $cancel\n\n$single: $once';
}

/// Whether the plan includes the template at [index]. If not, this offers Pro
/// and returns true only if the user got it.
Future<bool> ensureTemplate(BuildContext context, int index) async {
  final billing = context.read<BillingService>();
  if (!isProTemplate(index) || !await billing.limitsApply()) return true;
  if (!context.mounted) return false;
  await openPro(
    context,
    reason:
        '${resumeTemplates[index]} is a Pro template. The free plan has '
        '$freeTemplateCount templates.',
  );
  return billing.isPro;
}

/// Tells a screen whether the limits of the free plan apply, and rebuilds it
/// when that changes.
mixin PlanLimits<T extends StatefulWidget> on State<T> {
  /// Null until it is known.
  bool? limited;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _check(context.watch<BillingService>());
  }

  Future<void> _check(BillingService billing) async {
    final value = await billing.limitsApply();
    if (mounted && value != limited) setState(() => limited = value);
  }
}

class ProScreen extends StatefulWidget {
  const ProScreen({super.key, this.reason});

  final String? reason;

  @override
  State<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends State<ProScreen> {
  List<PlanOption>? _options;
  String? _message;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _run((billing) async {
      final options = await billing.options();
      if (mounted) setState(() => _options = options);
      return null;
    });
  }

  /// [action] returns what to tell the user, or null.
  Future<void> _run(
    Future<String?> Function(BillingService billing) action,
  ) async {
    final billing = context.read<BillingService>();
    setState(() {
      _busy = true;
      _message = null;
    });
    String? message;
    try {
      message = await action(billing);
    } on BillingFailure catch (e) {
      message = e.message;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = message;
    });
  }

  Future<void> _manage(String url) async {
    try {
      await SplashScreen.withoutReplay(
        () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = 'Open Google Play > Payments and subscriptions.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final billing = context.watch<BillingService>();
    final manageUrl = billing.manageUrl;
    return Scaffold(
      appBar: AppBar(title: const Text('$appName Pro')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 26),
                decoration: BoxDecoration(
                  gradient: appGradient,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.workspace_premium,
                      size: 60,
                      color: appAmber,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      billing.isPro ? 'You have Pro' : 'Apply to more jobs',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (widget.reason != null && !billing.isPro) ...[
                      const SizedBox(height: 10),
                      Text(
                        widget.reason!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: appOnGradient, height: 1.4),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  children: [
                    _benefit(
                      Icons.description_outlined,
                      'As many resumes as you like',
                      'Free: $freeResumeLimit',
                    ),
                    const SizedBox(height: 16),
                    _benefit(
                      Icons.dashboard_customize_outlined,
                      'All ${resumeTemplates.length} templates',
                      'Free: $freeTemplateCount',
                    ),
                    const SizedBox(height: 16),
                    _benefit(
                      Icons.auto_awesome,
                      '$proAiUses AI uses a month',
                      'Free: $freeAiUses',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (billing.isPro) ...[
                if (manageUrl != null)
                  AppButton(
                    label: 'Manage subscription',
                    icon: Icons.open_in_new,
                    onPressed: () => _manage(manageUrl),
                  ),
              ] else
                ..._offers(),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(_message!, textAlign: TextAlign.center),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _offers() {
    final options = _options;
    return [
      if (_busy)
        const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
      if (options != null) ...[
        for (final option in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppButton(
              label: '${option.name}: ${option.price}',
              onPressed: _busy
                  ? null
                  : () => _run((billing) async {
                      await billing.buy(option);
                      return null;
                    }),
            ),
          ),
        if (options.isEmpty)
          const Text(
            'Pro cannot be bought right now. Try again later.',
            textAlign: TextAlign.center,
            style: TextStyle(color: appMuted),
          ),
        if (options.isNotEmpty)
          Text(
            paymentTerms(options),
            textAlign: TextAlign.center,
            style: const TextStyle(color: appMuted, fontSize: 13, height: 1.4),
          ),
      ],
      const SizedBox(height: 8),
      TextButton(
        onPressed: _busy
            ? null
            : () => _run(
                (billing) async => await billing.restore()
                    ? null
                    : 'No earlier purchase was found for this account.',
              ),
        child: const Text('Restore purchases'),
      ),
    ];
  }

  Widget _benefit(IconData icon, String title, String free) => Row(
    children: [
      IconBadge(icon, color: appGreen),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(free, style: const TextStyle(color: appMuted, fontSize: 13)),
          ],
        ),
      ),
    ],
  );
}
