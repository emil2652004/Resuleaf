import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'brand.dart';
import 'features/ai/ai_prefs.dart';
import 'features/ai/ai_service.dart';
import 'features/ai/ai_tools_screen.dart';
import 'features/ai/ats_screen.dart';
import 'features/ai/http_ai_service.dart';
import 'features/ai/upload_screen.dart';
import 'features/auth/auth_config.dart';
import 'features/auth/auth_service.dart';
import 'features/auth/new_password_screen.dart';
import 'features/auth/profile_screen.dart';
import 'features/auth/setup_required_screen.dart';
import 'features/auth/supabase_auth_service.dart';
import 'features/auth/welcome_screen.dart';
import 'features/billing/billing_service.dart';
import 'features/billing/revenuecat_billing.dart';
import 'features/onboarding/onboarding.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/resume_builder/templates_screen.dart';
import 'features/resumes/cloud_resume_repository.dart';
import 'features/resumes/resume_actions.dart';
import 'features/resumes/resume_list_notifier.dart';
import 'features/resumes/resume_repository.dart';
import 'features/resumes/resume_tile.dart';
import 'features/resumes/resumes_screen.dart';
import 'features/resumes/synced_resume_repository.dart';
import 'features/settings/settings_screen.dart';
import 'features/splash/splash_screen.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AuthService? auth;
  if (isSupabaseConfigured) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
    auth = SupabaseAuthService(Supabase.instance.client);
  }
  // The font's licence asks to be passed on with the font.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Noto Sans',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final onboarding = await Onboarding.load();
  runApp(
    SplashScreen(
      child: ResumeAIApp(auth: auth, onboarding: onboarding),
    ),
  );
}

class ResumeAIApp extends StatelessWidget {
  /// Null when the app was built without the Supabase settings.
  final AuthService? auth;

  /// Tests pass their own; the app stores resumes on the device and syncs them.
  final ResumeRepository Function(String userId)? repositoryFor;

  /// Tests pass their own; the app calls the backend.
  final AiService Function()? createAi;

  /// Tests pass their own; the app uses RevenueCat if it has a key.
  final BillingService Function()? createBilling;

  /// Null skips the introduction.
  final Onboarding? onboarding;

  const ResumeAIApp({
    super.key,
    required this.auth,
    this.repositoryFor,
    this.createAi,
    this.createBilling,
    this.onboarding,
  });

  @override
  Widget build(BuildContext context) {
    final auth = this.auth;
    if (auth == null) return buildApp('setup', const SetupRequiredScreen());

    // Each signed-in state gets its own MaterialApp, so signing in or out
    // also drops every screen that was open.
    return ChangeNotifierProvider<AuthService>.value(
      value: auth,
      child: ListenableBuilder(
        listenable: auth,
        builder: (context, _) {
          final user = auth.user;
          if (user == null) {
            return buildApp('signed-out', buildSignedOut());
          }
          if (auth.needsNewPassword) {
            return buildApp('new-password', const NewPasswordScreen());
          }
          return MultiProvider(
            key: ValueKey(user.id),
            providers: [
              ChangeNotifierProvider(
                create: (_) => ResumeListNotifier(
                  repositoryFor?.call(user.id) ??
                      SyncedResumeRepository(
                        local: LocalResumeRepository(userId: user.id),
                        cloud: SupabaseResumeRepository(
                          Supabase.instance.client,
                          userId: user.id,
                        ),
                      ),
                )..load(),
              ),
              ChangeNotifierProvider(create: (_) => AiPrefs(user.id)),
              Provider<AiService>(
                create: (_) =>
                    createAi?.call() ??
                    HttpAiService(
                      baseUrl: aiApiUrl,
                      accessToken: auth.accessToken,
                    ),
                dispose: (_, ai) => ai.dispose(),
              ),
              ChangeNotifierProvider<BillingService>(
                lazy: false,
                create: (context) =>
                    createBilling?.call() ??
                    (isBillingConfigured
                        ? RevenueCatBilling(
                            userId: user.id,
                            syncServer: context.read<AiService>().refreshPlan,
                          )
                        : NoBilling()),
              ),
            ],
            child: buildApp(user.id, const DashboardScreen()),
          );
        },
      ),
    );
  }

  Widget buildSignedOut() {
    final onboarding = this.onboarding;
    if (onboarding == null) return const WelcomeScreen();
    return ValueListenableBuilder(
      valueListenable: onboarding,
      builder: (_, pending, _) => pending
          ? OnboardingScreen(onDone: onboarding.finish)
          : const WelcomeScreen(),
    );
  }

  Widget buildApp(String state, Widget home) {
    return MaterialApp(
      key: ValueKey(state),
      debugShowCheckedModeBanner: false,
      title: appName,
      theme: buildAppTheme(),
      home: home,
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;

  /// Coming back to the app picks up changes from other devices, and retries
  /// anything that could not be sent.
  late final AppLifecycleListener lifecycle = AppLifecycleListener(
    onResume: () => context.read<ResumeListNotifier>().sync(),
  );

  @override
  void initState() {
    super.initState();
    lifecycle;
  }

  @override
  void dispose() {
    lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: [
            buildDashboard(),
            const ResumesScreen(),
            const AiToolsScreen(),
            const ProfileScreen(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description),
            label: 'Resumes',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'AI Tools',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget buildDashboard() {
    final notifier = context.watch<ResumeListNotifier>();
    final recent = notifier.resumes.take(3).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          buildHeader(),
          const SizedBox(height: 26),
          const PageHeading(
            'Build your future.',
            subtitle: 'Create a resume that gets you noticed.',
          ),
          const SizedBox(height: 20),
          buildBanner(),
          const SizedBox(height: 20),
          pair(
            statCard(
              'My Resumes',
              notifier.isLoading || notifier.loadFailed
                  ? '–'
                  : '${notifier.resumes.length}',
              Icons.description_outlined,
              appBlue,
              () => setState(() => selectedIndex = 1),
            ),
            statCard(
              'ATS Analyses',
              '${context.watch<AiPrefs>().atsCount}',
              Icons.analytics_outlined,
              appPurple,
              () => openAtsChecker(context),
            ),
          ),
          const SizedBox(height: 28),
          SectionHeading(
            'Quick Actions',
            action: 'Explore tools',
            onAction: () => setState(() => selectedIndex = 2),
          ),
          const SizedBox(height: 10),
          pair(
            actionCard(
              Icons.auto_awesome,
              'AI Writer',
              'Improve your content',
              appBlue,
              () => openAiWriter(context),
            ),
            actionCard(
              Icons.analytics_outlined,
              'ATS Checker',
              'Check your resume',
              appPurple,
              () => openAtsChecker(context),
            ),
          ),
          const SizedBox(height: 12),
          pair(
            actionCard(
              Icons.upload_file,
              'Upload Resume',
              'Import existing resume',
              appGreen,
              () => openUpload(context),
            ),
            actionCard(
              Icons.dashboard_customize_outlined,
              'Templates',
              'Explore designs',
              appAmber,
              () => openTemplates(context),
            ),
          ),
          const SizedBox(height: 28),
          SectionHeading(
            'Recent Resumes',
            action: 'View all',
            onAction: () => setState(() => selectedIndex = 1),
          ),
          const SizedBox(height: 10),
          if (notifier.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (notifier.loadFailed)
            Center(
              child: TextButton(
                onPressed: notifier.load,
                child: const Text('Could not load your resumes. Try again'),
              ),
            )
          else if (recent.isEmpty)
            AppCard(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
              child: EmptyState(
                title: 'No resumes yet',
                text: 'Your created resumes will appear here.',
                button: 'Create your first resume',
                onPressed: () => openResumeBuilder(context),
              ),
            )
          else
            for (final resume in recent)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ResumeTile(
                  resume: resume,
                  onTap: () => openResumePreview(context, resume),
                ),
              ),
        ],
      ),
    );
  }

  Widget buildHeader() {
    return Row(
      children: [
        Container(
          height: 46,
          width: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: logoBackground,
            border: Border.all(color: appBorder),
          ),
          alignment: Alignment.center,
          child: const AppLogo(size: 34),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Shrinks rather than breaking in the middle of the name.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  appName,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                'Your career, upgraded by AI',
                style: TextStyle(color: appMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Settings',
          onPressed: () => openSettings(context),
          style: IconButton.styleFrom(
            backgroundColor: appSurface,
            side: const BorderSide(color: appBorder),
          ),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    );
  }

  /// The invitation to create a resume.
  Widget buildBanner() {
    // Large text needs the logo's room.
    final showLogo = MediaQuery.textScalerOf(context).scale(10) <= 13;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: appGradient,
        boxShadow: [
          BoxShadow(
            color: appBlue.withValues(alpha: 0.18),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (showLogo)
            const Positioned(
              right: 8,
              bottom: 8,
              child: ExcludeSemantics(child: AppLogo(size: 104)),
            ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your next opportunity\nstarts here.',
                  // Larger, "opportunity" would not fit on a line.
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.6),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    height: 1.25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Create a professional resume with the power of AI.',
                  style: TextStyle(color: appOnGradient, height: 1.4),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: () => openResumeBuilder(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF343B8F),
                    minimumSize: const Size(64, 50),
                  ),
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('Create Resume'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Two cards next to each other, equally tall.
  Widget pair(Widget left, Widget right) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const SizedBox(width: 12),
          Expanded(child: right),
        ],
      ),
    );
  }

  Widget statCard(
    String title,
    String count,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(icon, color: color, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  count,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: appMuted, fontSize: 13)),
        ],
      ),
    );
  }

  Widget actionCard(
    IconData icon,
    String title,
    String subtitle,
    Color color,
    VoidCallback onTap,
  ) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon, color: color),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: appMuted, fontSize: 13, height: 1.35),
          ),
        ],
      ),
    );
  }
}
