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

const Color background = Color(0xFF080B16);
const Color surface = Color(0xFF11182B);
const Color primaryBlue = Color(0xFF657BFF);
const Color purple = Color(0xFFA56BFF);
const Color muted = Color(0xFF929BB5);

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
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryBlue,
          brightness: Brightness.dark,
        ),
      ),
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
        backgroundColor: surface,
        indicatorColor: primaryBlue.withValues(alpha: 0.2),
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
            label: 'Resumes',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            label: 'AI Tools',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // App header
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: logoBackground,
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
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      'YOUR CAREER. UPGRADED BY AI.',
                      style: TextStyle(
                        color: muted,
                        fontSize: 11,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: () => openSettings(context),
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),

          const SizedBox(height: 32),

          const Text(
            'Hello, there 👋',
            style: TextStyle(color: muted, fontSize: 15),
          ),
          const SizedBox(height: 7),
          const Text(
            'Build your future.',
            style: TextStyle(
              fontSize: 29,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Create a resume that gets you noticed.',
            style: TextStyle(color: muted, fontSize: 14),
          ),

          const SizedBox(height: 25),

          // AI Resume Builder banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF3549B8),
                  Color(0xFF633C9B),
                  Color(0xFF25214F),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: primaryBlue.withValues(alpha: 0.18),
                  blurRadius: 25,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.white),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'AI POWERED RESUME BUILDER',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Your next opportunity\nstarts here.',
                  style: TextStyle(
                    fontSize: 25,
                    height: 1.25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Create a professional resume with the power of AI.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => openResumeBuilder(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF343B8F),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 19),
                  label: const Text(
                    'Create Resume',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 27),

          // Statistics
          Row(
            children: [
              Expanded(
                child: statCard(
                  'My Resumes',
                  notifier.isLoading || notifier.loadFailed
                      ? '–'
                      : '${notifier.resumes.length}',
                  Icons.description_outlined,
                  primaryBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: statCard(
                  'ATS Analyses',
                  '${context.watch<AiPrefs>().atsCount}',
                  Icons.analytics_outlined,
                  purple,
                ),
              ),
            ],
          ),

          const SizedBox(height: 29),

          // Quick actions
          sectionTitle(
            'Quick Actions',
            'Explore tools',
            onAction: () => setState(() => selectedIndex = 2),
          ),
          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: actionCard(
                  Icons.auto_awesome,
                  'AI Writer',
                  'Improve your content',
                  primaryBlue,
                  () => openAiWriter(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: actionCard(
                  Icons.analytics_outlined,
                  'ATS Checker',
                  'Check your resume',
                  purple,
                  () => openAtsChecker(context),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: actionCard(
                  Icons.upload_file,
                  'Upload Resume',
                  'Import existing resume',
                  const Color(0xFF28D49B),
                  () => openUpload(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: actionCard(
                  Icons.dashboard_customize_outlined,
                  'Templates',
                  'Explore designs',
                  const Color(0xFFFFB45E),
                  () => openTemplates(context),
                ),
              ),
            ],
          ),

          const SizedBox(height: 29),

          // Recent resumes
          sectionTitle(
            'Recent Resumes',
            'View all',
            onAction: () => setState(() => selectedIndex = 1),
          ),
          const SizedBox(height: 15),

          if (notifier.isLoading)
            const Center(child: CircularProgressIndicator(color: primaryBlue))
          else if (notifier.loadFailed)
            Center(
              child: TextButton(
                onPressed: notifier.load,
                child: const Text('Could not load your resumes. Try again'),
              ),
            )
          else if (recent.isEmpty)
            emptyRecent()
          else
            for (final resume in recent)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ResumeTile(
                  resume: resume,
                  onTap: () => openResumePreview(context, resume),
                ),
              ),

          const SizedBox(height: 20),

          Center(
            child: Text(
              'Made for your next big opportunity ✨',
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget emptyRecent() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF252E48)),
      ),
      child: Column(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: primaryBlue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.description_outlined,
              color: primaryBlue,
              size: 29,
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'No resumes yet',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 7),
          const Text(
            'Your created resumes will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 15),
          TextButton(
            onPressed: () => openResumeBuilder(context),
            child: const Text('Create your first resume →'),
          ),
        ],
      ),
    );
  }

  Widget statCard(String title, String count, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFF252E48)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 23),
          const SizedBox(height: 16),
          Text(
            count,
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 3),
          Text(title, style: const TextStyle(color: muted, fontSize: 12)),
        ],
      ),
    );
  }

  Widget sectionTitle(
    String title,
    String action, {
    required VoidCallback onAction,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Text(
            action,
            style: const TextStyle(color: primaryBlue, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget actionCard(
    IconData icon,
    String title,
    String subtitle,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(19),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: const Color(0xFF252E48)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 5),
            Text(subtitle, style: const TextStyle(color: muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
