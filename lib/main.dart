import 'package:material_ui/material_ui.dart';

import 'features/resume_builder/resume_builder_screen.dart';
import 'features/resume_builder/resume_preview_screen.dart';

void main() {
  runApp(const ResumeAIApp());
}

const Color background = Color(0xFF080B16);
const Color surface = Color(0xFF11182B);
const Color primaryBlue = Color(0xFF657BFF);
const Color purple = Color(0xFFA56BFF);
const Color muted = Color(0xFF929BB5);

class ResumeAIApp extends StatelessWidget {
  const ResumeAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ResumeAI',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryBlue,
          brightness: Brightness.dark,
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final List<ResumeData> resumes = [];
  int selectedIndex = 0;

  Future<void> openResumeBuilder() async {
    final result = await Navigator.push<ResumeData>(
      context,
      MaterialPageRoute(builder: (_) => const ResumeBuilderScreen()),
    );

    if (result == null || !mounted) return;

    setState(() {
      resumes.add(result);
    });

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ResumePreviewScreen(resume: result)),
    );
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: surface,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: [
            buildDashboard(),
            buildPlaceholder('My Resumes', Icons.description_outlined),
            buildPlaceholder('AI Assistant', Icons.auto_awesome),
            buildPlaceholder('Profile', Icons.person_outline),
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
                  gradient: const LinearGradient(colors: [primaryBlue, purple]),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ResumeAI',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'YOUR CAREER. UPGRADED BY AI.',
                    style: TextStyle(
                      color: muted,
                      fontSize: 9,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              IconButton(
                onPressed: () => showMessage('Notifications coming soon'),
                icon: const Icon(Icons.notifications_none),
              ),
              CircleAvatar(
                radius: 19,
                backgroundColor: primaryBlue.withValues(alpha: 0.2),
                child: const Icon(Icons.person, color: primaryBlue),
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
                    Text(
                      'AI POWERED RESUME BUILDER',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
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
                  onPressed: openResumeBuilder,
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
                  '${resumes.length}',
                  Icons.description_outlined,
                  primaryBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: statCard(
                  'ATS Analyses',
                  '0',
                  Icons.analytics_outlined,
                  purple,
                ),
              ),
            ],
          ),

          const SizedBox(height: 29),

          // Quick actions
          sectionTitle('Quick Actions', 'Explore tools'),
          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: actionCard(
                  Icons.auto_awesome,
                  'AI Writer',
                  'Improve your content',
                  primaryBlue,
                  () => showMessage('AI Writer coming soon'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: actionCard(
                  Icons.analytics_outlined,
                  'ATS Checker',
                  'Check your resume',
                  purple,
                  () => showMessage('ATS Checker coming soon'),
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
                  () => showMessage('Resume upload coming soon'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: actionCard(
                  Icons.dashboard_customize_outlined,
                  'Templates',
                  'Explore designs',
                  const Color(0xFFFFB45E),
                  () => showMessage('Templates coming soon'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 29),

          // Recent resumes
          sectionTitle('Recent Resumes', 'View all'),
          const SizedBox(height: 15),

          Container(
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
                  onPressed: () =>
                      showMessage('Let’s create your first resume!'),
                  child: const Text('Create your first resume →'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Center(
            child: Text(
              'Made for your next big opportunity ✨',
              style: TextStyle(
                color: muted.withValues(alpha: 0.7),
                fontSize: 11,
              ),
            ),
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

  Widget sectionTitle(String title, String action) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const Spacer(),
        Text(action, style: const TextStyle(color: primaryBlue, fontSize: 12)),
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
            Text(subtitle, style: const TextStyle(color: muted, fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget buildPlaceholder(String title, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 55, color: primaryBlue),
          const SizedBox(height: 15),
          Text(
            title,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'This section is coming soon.',
            style: TextStyle(color: muted),
          ),
        ],
      ),
    );
  }
}
