import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../resume_builder/resume_builder_screen.dart';
import '../resumes/resume_actions.dart';
import '../resumes/resume_list_notifier.dart';
import 'ai_widgets.dart';
import 'upload_screen.dart';

/// Asks for a resume and a job description. The start of the ATS checker and
/// of job tailoring.
class JobForm extends StatefulWidget {
  const JobForm({
    super.key,
    required this.submitLabel,
    required this.submitIcon,
    required this.enabled,
    required this.onSubmit,
    this.initialResumeId,
    this.initialJob = '',
  });

  final String submitLabel;
  final IconData submitIcon;
  final bool enabled;
  final void Function(ResumeData resume, String jobDescription) onSubmit;
  final String? initialResumeId;
  final String initialJob;

  @override
  State<JobForm> createState() => _JobFormState();
}

class _JobFormState extends State<JobForm> {
  final _formKey = GlobalKey<FormState>();
  late final _job = TextEditingController(text: widget.initialJob);
  late String? _resumeId = widget.initialResumeId;

  @override
  void dispose() {
    _job.dispose();
    super.dispose();
  }

  // The limits of the backend, see jobMatchBody in backend/src/schemas.js.
  String? _validateJob(String? value) {
    final length = value?.trim().length ?? 0;
    if (length < 30) return 'Paste the full job description';
    if (length > 15000) return 'Too long. Paste only the job description';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final resumes = context.watch<ResumeListNotifier>().resumes;
    if (resumes.isEmpty) return const _NoResumes();

    // The chosen one may have been deleted on another device.
    final resume = resumes.firstWhere(
      (r) => r.id == _resumeId,
      orElse: () => resumes.first,
    );

    InputDecoration decoration(String label) => InputDecoration(
      labelText: label,
      alignLabelWithHint: true,
      filled: true,
      fillColor: appSurface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            // Rebuilt when the choice is made for the user.
            key: ValueKey(resume.id),
            initialValue: resume.id,
            isExpanded: true,
            dropdownColor: appSurface,
            decoration: decoration('Resume'),
            items: [
              for (final r in resumes)
                DropdownMenuItem(
                  value: r.id,
                  child: Text(r.title, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: widget.enabled
                ? (id) => setState(() => _resumeId = id)
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _job,
            enabled: widget.enabled,
            validator: _validateJob,
            minLines: 5,
            maxLines: 10,
            decoration: decoration('Job description'),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: widget.submitLabel,
            icon: widget.submitIcon,
            onPressed: widget.enabled
                ? () {
                    FocusScope.of(context).unfocus();
                    if (!_formKey.currentState!.validate()) return;
                    widget.onSubmit(resume, _job.text.trim());
                  }
                : null,
          ),
        ],
      ),
    );
  }
}

class _NoResumes extends StatelessWidget {
  const _NoResumes();

  @override
  Widget build(BuildContext context) {
    return AiCard(
      title: 'You need a resume first',
      children: [
        TextButton(
          onPressed: () => openResumeBuilder(context),
          child: const Text('Create a resume'),
        ),
        TextButton(
          onPressed: () => openUpload(context),
          child: const Text('Upload a resume'),
        ),
      ],
    );
  }
}
