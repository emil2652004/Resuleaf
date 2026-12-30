import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../ui.dart';
import '../resume_builder/resume_model.dart';
import '../resumes/resume_actions.dart';
import 'ai_service.dart';
import 'ai_widgets.dart';
import 'job_form.dart';

Future<void> openTailoring(
  BuildContext context, {
  String? resumeId,
  String jobDescription = '',
}) => Navigator.push(
  context,
  MaterialPageRoute<void>(
    builder: (_) =>
        TailorScreen(resumeId: resumeId, jobDescription: jobDescription),
  ),
);

/// Suggests a summary and an order of skills for one job. Nothing changes
/// until the user has reviewed the result in the builder and saved it.
class TailorScreen extends StatefulWidget {
  const TailorScreen({super.key, this.resumeId, this.jobDescription = ''});

  final String? resumeId;
  final String jobDescription;

  @override
  State<TailorScreen> createState() => _TailorScreenState();
}

class _TailorScreenState extends State<TailorScreen> with AiRequestState {
  ({ResumeData resume, TailorSuggestion suggestion})? _result;
  bool _useSummary = true;
  bool _useSkills = true;
  bool _asCopy = true;

  Future<void> _tailor(ResumeData resume, String job) async {
    if (!await confirmAiNotice(context) || !mounted) return;
    setState(() => _result = null);
    final suggestion = await runAi((ai) => ai.tailor(resume, job));
    if (suggestion == null) return;
    setState(() {
      _result = (resume: resume, suggestion: suggestion);
      _useSummary = _useSkills = true;
    });
  }

  Future<void> _review(ResumeData resume, TailorSuggestion suggestion) async {
    var draft = resume.copyWith(
      summary: _useSummary ? suggestion.summary : null,
      skills: _useSkills ? mergeSkills(suggestion.skills, resume.skills) : null,
    );
    if (_asCopy) {
      draft = draft.copyWith(
        id: const Uuid().v4(),
        title: '${resume.title} (tailored)',
        createdAt: DateTime.now().toUtc(),
      );
    }
    final saved = await openResumeBuilder(
      context,
      existing: draft,
      reviewNotice:
          'Check the summary and skills. Nothing is saved until you tap Save.',
    );
    if (saved && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('Job Tailoring')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Get a summary and skills list that fit one job, using only '
                'what your resume already says.',
                style: TextStyle(color: appMuted, height: 1.45),
              ),
              const SizedBox(height: 18),
              JobForm(
                submitLabel: 'Suggest changes',
                submitIcon: Icons.auto_awesome,
                enabled: !aiBusy,
                onSubmit: _tailor,
                initialResumeId: widget.resumeId,
                initialJob: widget.jobDescription,
              ),
              if (aiBusy) const AiProgress('Tailoring your resume…'),
              if (aiError != null)
                AiErrorText(aiError!, limitReached: aiLimitReached),
              if (result != null) ...[
                const SizedBox(height: 24),
                ..._suggestions(result.resume, result.suggestion),
              ],
              const AiUsageText(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _suggestions(ResumeData resume, TailorSuggestion suggestion) => [
    AiCard(
      title: 'Summary',
      icon: Icons.subject,
      color: appPurple,
      children: [
        LabeledText('Now', resume.summary),
        LabeledText('Suggestion', suggestion.summary, suggestion: true),
        _choice(
          'Use this summary',
          _useSummary,
          (value) => _useSummary = value,
        ),
      ],
    ),
    AiCard(
      title: 'Skills',
      icon: Icons.psychology_outlined,
      children: [
        LabeledText('Now', resume.skills),
        LabeledText(
          'Suggestion: most relevant first',
          mergeSkills(suggestion.skills, resume.skills),
          suggestion: true,
        ),
        _choice('Use these skills', _useSkills, (value) => _useSkills = value),
      ],
    ),
    if (suggestion.missingSkills.isNotEmpty)
      AiCard(
        title: 'Asked for, but not in your resume',
        icon: Icons.search_off,
        color: appAmber,
        children: [
          KeywordChips(suggestion.missingSkills, color: appAmber),
          const SizedBox(height: 10),
          const Text(
            'These are not added for you. If you have one of them, add it '
            'while you review.',
            style: TextStyle(color: appMuted, fontSize: 12),
          ),
        ],
      ),
    _choice(
      'Save as a new resume and keep the original',
      _asCopy,
      (value) => _asCopy = value,
    ),
    const SizedBox(height: 10),
    AppButton(
      label: 'Review and save',
      icon: Icons.edit_outlined,
      onPressed: aiBusy || !(_useSummary || _useSkills)
          ? null
          : () => _review(resume, suggestion),
    ),
  ];

  Widget _choice(String label, bool value, ValueChanged<bool> set) => Material(
    type: MaterialType.transparency,
    child: CheckboxListTile(
      value: value,
      onChanged: (checked) => setState(() => set(checked ?? false)),
      title: Text(label, style: const TextStyle(fontSize: 14)),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
    ),
  );
}
