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

/// Everything filled in, the way real resumes look.
final ResumeData full = ResumeData(
  name: 'Priya Raman',
  email: 'priya.raman@example.com',
  phone: '+91 00000 00000',
  location: 'Bengaluru, India',
  linkedin: 'https://www.linkedin.com/in/priya-raman-example/',
  summary:
      'Backend developer with six years of experience in payment systems. '
      'Enjoys simple designs, careful tests and helping newer colleagues.',
  skills:
      'Java, Kotlin, Spring Boot, PostgreSQL, Kafka, Docker, Kubernetes, '
      'AWS, REST APIs, System design',
  experience: const [
    Experience(
      role: 'Senior Software Engineer',
      company: 'Example Payments',
      location: 'Remote',
      start: 'September 2021',
      end: presentDate,
      description:
          '• Led the move from one large service to eleven small ones, with no '
          'downtime for merchants during the eight months it took.\n'
          '• Cut the median response time from 420 ms to 95 ms.\n'
          '- Mentored four engineers; two were promoted.',
    ),
    Experience(
      role: 'Software Engineer',
      company: 'Sample Commerce',
      location: 'Chennai',
      start: 'September 2019',
      end: 'September 2021',
      description:
          'Worked on the order system in a team of six.\n\n'
          '* Built the returns flow used by 200 shops.\n'
          '* Wrote the on-call guide.',
    ),
  ],
  education: const [
    Education(
      institution: 'Example Institute of Technology',
      degree: 'B.Tech in Computer Science',
      year: '2015 – 2019',
      grade: 'CGPA 8.6/10',
    ),
  ],
  projects: const [
    Project(
      title: 'Ledger, an open-source bookkeeping library',
      link: 'github.com/example/ledger',
      description: 'Double-entry bookkeeping in 900 lines, with 1,200 stars.',
    ),
  ],
  certifications: const [
    Certification(
      name: 'Solutions Architect – Associate',
      issuer: 'Cloud Vendor',
      year: '2023',
    ),
  ],
  languages: const [
    LanguageSkill(name: 'English', level: 'Fluent'),
    LanguageSkill(name: 'Tamil', level: 'Native'),
  ],
);

final Map<String, ResumeData> cases = {
  'full': full,
  'awkward': full.copyWith(
    name: 'Maximiliana Featherstonehaugh-Venkatanarasimharajuvaripeta',
    email: 'maximiliana.featherstonehaugh.venkata@mail.example-company.com',
    location: 'Thiruvananthapuram, Kerala, India (open to relocation)',
    linkedin: 'not a web address é',
    education: [
      Education(
        degree: 'Integrated Master of Science in Applied Mathematics ' * 3,
        institution: 'Example University',
        year: '2014 – 2019, with a gap year in between',
      ),
    ],
    skills: 'Planning and running workshops for large groups of people, SQL',
  ),
  'extras': full.copyWith(
    jobTitle: 'Senior Backend Developer',
    website: 'https://github.com/priya-raman-example',
    awards: const [
      Award(
        title: 'Engineer of the Year',
        issuer: 'Example Payments',
        year: '2023',
        description: 'For the move to small services.',
      ),
    ],
    volunteering: const [
      Volunteering(
        role: 'Coding mentor',
        organization: 'Example Library',
        period: '2020 – 2022',
        description: '• Taught 40 beginners.',
      ),
    ],
    customTitle: 'Publications, talks and professional memberships of note',
    customText: '• Ledgers for everyone, Example Conf 2022\nMember of a guild.',
  ),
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
        if (const ['typical', 'full'].contains(entry.key) ||
            entry.key == 'empty') {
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
