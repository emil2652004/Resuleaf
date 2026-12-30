import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../resumes/resume_actions.dart';
import 'pdf/resume_pdf.dart';
import 'resume_builder_screen.dart';
import 'template_picker.dart';

Future<void> openTemplates(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => const TemplatesScreen()),
);

final _sample = ResumeData(
  title: 'Sample',
  name: 'Alex Sample',
  email: 'alex@example.com',
  phone: '555 0100',
  location: 'Example City',
  linkedin: 'linkedin.com/in/example',
  summary:
      'Product designer who turns complex tasks into simple screens, from '
      'first sketch to release.',
  skills: 'User research, Wireframes, Prototyping, Design systems, Writing',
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
      description:
          'Redesigned the checkout with the support team\n'
          'Built a shared library of components',
    ),
    Experience(
      company: 'Sample Agency',
      role: 'Junior Designer',
      description: 'Designed websites for small businesses',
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

class _TemplatesScreenState extends State<TemplatesScreen> {
  int _selected = 0;

  Future<void> _use() async {
    final saved = await openResumeBuilder(context, templateIndex: _selected);
    if (saved && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        backgroundColor: appBackground,
        title: const Text('Templates'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: TemplatePicker(
                selected: _selected,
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
                initialPageFormat: PdfPageFormat.a4,
                pdfPreviewPageDecoration: const BoxDecoration(
                  color: Colors.white,
                ),
                loadingWidget: const CircularProgressIndicator(color: appBlue),
                onError: (_, _) => const Center(
                  child: Text('This template could not be shown.'),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: AppButton(
                label: 'Use ${resumeTemplates[_selected]}',
                icon: Icons.add,
                onPressed: _use,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
