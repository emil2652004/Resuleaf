import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/resume_builder/pdf/resume_pdf.dart';
import 'package:mobile/features/resume_builder/resume_model.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Set PDF_OUT to a folder to keep the generated files and look at them.
final String? outputFolder = Platform.environment['PDF_OUT'];

ResumeData resume({
  String name = 'Asha Menon',
  String summary = 'Developer who enjoys building useful apps.',
  String skills = 'Dart, Flutter, SQL, Git, REST APIs',
  int jobs = 2,
  String description = '• Built features.\n• Fixed bugs.',
  bool extras = true,
}) => ResumeData(
  name: name,
  email: 'asha@example.com',
  phone: '+91 00000 00000',
  location: 'Kochi, India',
  linkedin: 'linkedin.com/in/asha',
  summary: summary,
  skills: skills,
  education: const [
    Education(institution: 'State University', degree: 'B.Tech', year: '2025'),
  ],
  experience: [
    for (var i = 1; i <= jobs; i++)
      Experience(
        company: 'Company $i',
        role: 'Role $i',
        description: description,
      ),
  ],
  projects: extras
      ? const [Project(title: 'Budget app', link: 'x.dev', description: 'd')]
      : const [],
  certifications: extras
      ? const [Certification(name: 'Cloud', issuer: 'Vendor', year: '2024')]
      : const [],
  languages: extras
      ? const [LanguageSkill(name: 'English', level: 'Fluent')]
      : const [],
);

final String longText = List.generate(
  90,
  (i) => 'Sentence ${i + 1} describes another piece of the work in detail.',
).join(' ');

final Map<String, ResumeData> cases = {
  'typical': resume(),
  'empty': ResumeData.fromJson({'name': 'Only Name'}),
  'long': resume(summary: longText, description: longText),
  'manyjobs': resume(
    jobs: 9,
    description: List.generate(5, (i) => '• Result number $i.').join('\n'),
  ),
  'manyskills': resume(
    skills: List.generate(150, (i) => 'Skill ${i + 1}').join(', '),
  ),
  'names': resume(
    name: 'Zoë Ångström-Łukasiewicz Дмитрий Ελένη',
    summary: 'Salary ₹12,00,000 • café, naïve, façade, São Paulo, Ærø.',
  ),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ResumeFonts fonts;

  setUpAll(() async => fonts = await ResumeFonts.load());

  for (var template = 0; template < resumeTemplates.length; template++) {
    for (final entry in cases.entries) {
      test('${resumeTemplates[template]} builds: ${entry.key}', () async {
        final document = composeResumePdf(entry.value, template, fonts);
        final bytes = await document.save();
        final pages = document.document.pdfPageList.pages.length;
        if (outputFolder != null) {
          File('$outputFolder/${template}_${entry.key}.pdf')
              .writeAsBytesSync(bytes);
        }

        expect(bytes, isNotEmpty);
        if (entry.key == 'typical' || entry.key == 'empty') {
          expect(pages, 1);
        }
        if (entry.key == 'long' || entry.key == 'manyjobs') {
          expect(pages, greaterThan(1));
        }
      });
    }
  }

  test('the bundled fonts have the needed characters', () {
    final document = PdfDocument();
    for (final font in [fonts.regular, fonts.bold]) {
      final pdfFont =
          font.getFont(pw.Context(document: document)) as PdfTtfFont;
      for (final rune in '₹•éÅŁçøΕλДж’'.runes) {
        expect(
          pdfFont.font.charToGlyphIndexMap,
          contains(rune),
          reason: String.fromCharCode(rune),
        );
      }
    }
  });
}
