import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../ui.dart';
import '../billing/pro_screen.dart';
import '../resumes/resume_actions.dart';
import 'pdf/resume_pdf.dart';
import 'resume_model.dart';
import 'template_picker.dart';

Future<void> openTemplates(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => const TemplatesScreen()),
);

final _sample = ResumeData(
  title: 'Sample',
  name: 'Alex Sample',
  jobTitle: 'Product Designer',
  email: 'alex@example.com',
  phone: '555 0100',
  location: 'Example City',
  linkedin: 'linkedin.com/in/example',
  summary:
      'Product designer who turns complex tasks into simple screens, from '
      'first sketch to release.',
  skills:
      'User research, Wireframes, Prototyping, Design systems, Writing, '
      'Accessibility',
  education: const [
    Education(
      institution: 'Example University',
      degree: 'BA Design',
      year: '2020',
    ),
  ],
  experience: const [
    Experience(
      company: 'Example Studio',
      role: 'Product Designer',
      start: 'Mar 2022',
      end: presentDate,
      description:
          '• Redesigned the checkout together with the support team\n'
          '• Built a shared library of components for three products\n'
          '• Ran monthly tests with customers',
    ),
    Experience(
      company: 'Sample Agency',
      role: 'Junior Designer',
      start: 'Jul 2020',
      end: 'Feb 2022',
      description:
          '• Designed websites for small businesses\n'
          '• Took over the style guide',
    ),
  ],
  projects: const [
    Project(
      title: 'Type Garden',
      link: 'example.com/type-garden',
      description: 'A free guide to choosing fonts, read in 40 countries.',
    ),
  ],
  certifications: const [
    Certification(
      name: 'Accessible Design',
      issuer: 'Example Institute',
      year: '2023',
    ),
  ],
  languages: const [
    LanguageSkill(name: 'English', level: 'Fluent'),
    LanguageSkill(name: 'Spanish', level: 'Basic'),
  ],
);

/// Shows every template with sample text, and starts a resume with one.
class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> with PlanLimits {
  int _selected = 0;

  Future<void> _use() async {
    final template = _selected;
    if (!await ensureTemplate(context, template) || !mounted) return;
    final saved = await openResumeBuilder(context, templateIndex: template);
    if (saved && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final name = resumeTemplates[_selected];
    final locked = limited == true && isProTemplate(_selected);
    return Scaffold(
      appBar: AppBar(title: const Text('Templates')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 10),
              child: TemplatePicker(
                selected: _selected,
                showLocks: limited == true,
                onSelected: (index) => setState(() => _selected = index),
              ),
            ),
            Expanded(
              child: PdfPreview(
                key: ValueKey(_selected),
                build: (_) async => composeResumePdf(
                  _sample,
                  _selected,
                  await ResumeFonts.load(),
                ).save(),
                useActions: false,
                scrollViewDecoration: const BoxDecoration(color: appField),
                initialPageFormat: PdfPageFormat.a4,
                pdfPreviewPageDecoration: const BoxDecoration(
                  color: Colors.white,
                ),
                loadingWidget: const CircularProgressIndicator(),
                onError: (_, _) => const Center(
                  child: Text('This template could not be shown.'),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: AppButton(
                label: locked ? 'Unlock $name with Pro' : 'Use $name',
                icon: locked ? Icons.lock_outline : Icons.add,
                onPressed: _use,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
