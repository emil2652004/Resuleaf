import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../ui.dart';
import '../resume_builder/resume_model.dart';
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
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const PageHeading(
          'AI Tools',
          subtitle: 'Get your resume ready for the next job.',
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
          appPurple,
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
        const SizedBox(height: 14),
        const InfoNote(aiPrivacyNotice, icon: Icons.shield_outlined),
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
      child: AppTile(
        onTap: onTap,
        leading: IconBadge(icon, color: color, size: 46),
        title: title,
        subtitle: subtitle,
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
      builder: (sheet) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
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
