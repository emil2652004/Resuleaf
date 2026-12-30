import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../ui.dart';
import '../resume_builder/resume_model.dart';
import 'ai_prefs.dart';
import 'ai_service.dart';
import 'ai_widgets.dart';
import 'job_form.dart';
import 'tailor_screen.dart';

Future<void> openAtsChecker(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => const AtsScreen()),
);

/// Scores a resume against a job description.
class AtsScreen extends StatefulWidget {
  const AtsScreen({super.key});

  @override
  State<AtsScreen> createState() => _AtsScreenState();
}

class _AtsScreenState extends State<AtsScreen> with AiRequestState {
  ({ResumeData resume, String job, AtsReport report})? _result;

  Future<void> _check(ResumeData resume, String job) async {
    if (!await confirmAiNotice(context) || !mounted) return;
    setState(() => _result = null);
    final report = await runAi((ai) => ai.atsScore(resume, job));
    if (report == null || !mounted) return;
    setState(() => _result = (resume: resume, job: job, report: report));
    await context.read<AiPrefs>().countAtsAnalysis();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('ATS Checker')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Many employers filter resumes by software first. See how well '
                'yours matches a job.',
                style: TextStyle(color: appMuted, height: 1.45),
              ),
              const SizedBox(height: 18),
              JobForm(
                submitLabel: 'Check my resume',
                submitIcon: Icons.analytics_outlined,
                enabled: !aiBusy,
                onSubmit: _check,
              ),
              if (aiBusy) const AiProgress('Comparing with the job…'),
              if (aiError != null)
                AiErrorText(aiError!, limitReached: aiLimitReached),
              if (result != null) ...[
                const SizedBox(height: 24),
                ..._report(result.report),
                OutlinedButton.icon(
                  onPressed: () => openTailoring(
                    context,
                    resumeId: result.resume.id,
                    jobDescription: result.job,
                  ),
                  icon: const Icon(Icons.tune),
                  label: const Text('Tailor my resume to this job'),
                ),
              ],
              const AiUsageText(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _report(AtsReport report) => [
    AppCard(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
      child: Column(
        children: [
          ScoreRing(report.score),
          const SizedBox(height: 14),
          const Text(
            'An estimate. Every employer’s system works differently.',
            textAlign: TextAlign.center,
            style: TextStyle(color: appMuted, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    ),
    const SizedBox(height: 14),
    if (report.fixes.isNotEmpty)
      AiCard(
        title: 'Top fixes',
        icon: Icons.build_outlined,
        children: [
          for (final (i, fix) in report.fixes.indexed)
            _line(
              Text(
                '${i + 1}.',
                style: const TextStyle(
                  color: appLink,
                  height: 1.4,
                  fontWeight: FontWeight.bold,
                ),
              ),
              fix,
            ),
        ],
      ),
    AiCard(
      title: 'Matched keywords (${report.matchedKeywords.length})',
      icon: Icons.check,
      color: appGreen,
      children: [
        report.matchedKeywords.isEmpty
            ? const Text('None yet', style: TextStyle(color: appMuted))
            : KeywordChips(report.matchedKeywords, color: appGreen),
      ],
    ),
    AiCard(
      title: 'Missing keywords (${report.missingKeywords.length})',
      icon: Icons.search_off,
      color: appAmber,
      children: [
        if (report.missingKeywords.isEmpty)
          const Text('None', style: TextStyle(color: appMuted))
        else ...[
          KeywordChips(report.missingKeywords, color: appAmber),
          const SizedBox(height: 10),
          const Text(
            'Add only the ones that are true for you.',
            style: TextStyle(color: appMuted, fontSize: 12),
          ),
        ],
      ],
    ),
    if (report.warnings.isNotEmpty)
      AiCard(
        title: 'Formatting warnings',
        icon: Icons.warning_amber,
        color: appAmber,
        children: [
          for (final warning in report.warnings)
            _line(
              const Padding(
                padding: EdgeInsets.only(top: 7),
                child: Icon(Icons.circle, color: appAmber, size: 6),
              ),
              warning,
            ),
        ],
      ),
  ];

  Widget _line(Widget leading, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        leading,
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
      ],
    ),
  );
}

/// A score from 0 to 100 inside a ring that fills up to it.
class ScoreRing extends StatelessWidget {
  const ScoreRing(this.score, {super.key});

  final int score;

  @override
  Widget build(BuildContext context) {
    final (color, verdict) = switch (score) {
      >= 75 => (appGreen, 'Strong match'),
      >= 50 => (appAmber, 'Fair match'),
      _ => (Colors.redAccent, 'Weak match'),
    };
    return Semantics(
      label: 'ATS score $score out of 100. $verdict',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 170,
        child: Stack(
          alignment: Alignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: score / 100),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) => SizedBox.square(
                dimension: 156,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: 13,
                  strokeCap: StrokeCap.round,
                  color: color,
                  backgroundColor: appBorder,
                ),
              ),
            ),
            // Large system fonts must not push the text out of the ring.
            SizedBox(
              width: 110,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Text(
                      '$score',
                      style: const TextStyle(
                        fontSize: 42,
                        height: 1.1,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(verdict, style: TextStyle(color: color)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
