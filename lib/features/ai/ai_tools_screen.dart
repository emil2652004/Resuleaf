import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../resume_builder/resume_builder_screen.dart';
import '../resumes/resume_actions.dart';
import '../resumes/resume_list_notifier.dart';
import '../resumes/resume_tile.dart';
import 'ai_widgets.dart';
import 'ats_screen.dart';
import 'tailor_screen.dart';
import 'upload_screen.dart';

/// The AI Tools tab.
class AiToolsScreen extends StatelessWidget {
  const AiToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        const Text(
          'AI Tools',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        _tool(
          Icons.auto_awesome,
          'AI Writer',
          'Improve your summary and job descriptions',
          appBlue,
          () => openAiWriter(context),
        ),
        _tool(
          Icons.analytics_outlined,
          'ATS Checker',
          'Score your resume against a job',
          const Color(0xFFA56BFF),
          () => openAtsChecker(context),
        ),
        _tool(
          Icons.tune,
          'Job Tailoring',
          'Fit your summary and skills to a job',
          appAmber,
          () => openTailoring(context),
        ),
        _tool(
          Icons.upload_file,
          'Upload Resume',
          'Import a PDF or Word file',
          appGreen,
          () => openUpload(context),
        ),
        const AiUsageText(),
        const SizedBox(height: 16),
        const Text(
          aiPrivacyNotice,
          style: TextStyle(color: appMuted, fontSize: 12, height: 1.4),
        ),
      ],
    );
  }

  Widget _tool(
    IconData icon,
    String title,
    String subtitle,
    Color color,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: appSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(17),
          side: const BorderSide(color: appBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
          leading: Icon(icon, color: color),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(color: appMuted, fontSize: 12),
          ),
          trailing: const Icon(Icons.chevron_right, color: appMuted),
        ),
      ),
    );
  }
}

/// The AI writer lives in the builder, next to the fields it improves. This
/// opens the builder, after asking which resume if there are several.
Future<void> openAiWriter(BuildContext context) async {
  final resumes = context.read<ResumeListNotifier>().resumes;
  var chosen = resumes.firstOrNull;
  if (resumes.length > 1) {
    chosen = await showModalBottomSheet<ResumeData>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: appBackground,
      builder: (sheet) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Which resume?',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          for (final resume in resumes)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ResumeTile(
                resume: resume,
                onTap: () => Navigator.pop(sheet, resume),
              ),
            ),
        ],
      ),
    );
    if (chosen == null) return;
  }
  if (!context.mounted) return;
  await openResumeBuilder(
    context,
    existing: chosen,
    hint: 'Tap “Improve with AI” under the summary or a job.',
  );
}
