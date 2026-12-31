import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/resume_builder/resume_model.dart';

ResumeData sample() => ResumeData(
  title: 'Backend roles',
  templateIndex: 2,
  name: 'Zoë Ångström',
  email: 'zoe@example.com',
  phone: '+91 00000 00000',
  location: 'Kochi',
  linkedin: 'linkedin.com/in/zoe',
  summary: 'Line one\nLine two • ₹',
  skills: 'Dart, SQL',
  education: const [
    Education(institution: 'MIT', degree: 'BSc', year: '2025', grade: '9.1'),
  ],
  experience: const [
    Experience(
      company: 'Acme',
      role: 'Dev',
      location: 'Remote',
      start: 'Jan 2022',
      end: presentDate,
      description: 'Built things',
    ),
  ],
  projects: const [Project(title: 'App', link: 'x.dev', description: 'd')],
  certifications: const [Certification(name: 'C', issuer: 'I', year: '2024')],
  languages: const [LanguageSkill(name: 'English', level: 'Fluent')],
  jobTitle: 'Developer',
  website: 'zoe.dev',
  awards: const [
    Award(title: 'Prize', issuer: 'I', year: '2023', description: 'd'),
  ],
  volunteering: const [
    Volunteering(role: 'Mentor', organization: 'O', period: '2022'),
  ],
  customTitle: 'Interests',
  customText: 'Chess',
);

/// Goes through an encoded string, as saving to disk would.
ResumeData roundTrip(ResumeData r) => ResumeData.fromJson(
  jsonDecode(jsonEncode(r.toJson())) as Map<String, dynamic>,
);

void main() {
  test('a resume survives a JSON round-trip unchanged', () {
    final original = sample();
    final restored = roundTrip(original);

    expect(restored.toJson(), original.toJson());
    expect(restored.createdAt, original.createdAt);
    expect(restored.updatedAt, original.updatedAt);
  });

  test('new resumes get distinct ids and default metadata', () {
    final a = ResumeData.fromJson({});
    final b = ResumeData.fromJson({});

    expect(a.id, isNot(b.id));
    expect(a.title, ResumeData.defaultTitle);
    expect(a.templateIndex, 0);
    expect(a.updatedAt, a.createdAt);
    expect(a.education, isEmpty);
  });

  test('copyWith changes only what is passed', () {
    final original = sample();
    final copy = original.copyWith(title: 'Renamed');

    expect(copy.toJson(), {...original.toJson(), 'title': 'Renamed'});
  });

  test('every section and unusual text survive the round-trip', () {
    final odd = sample().copyWith(
      summary: 'Quotes " and \\ and \t tabs 👩‍💻 മലയാളം',
      experience: [
        for (var i = 0; i < 50; i++)
          Experience(company: 'C$i', description: 'x' * 5000),
      ],
    );
    expect(roundTrip(odd).toJson(), odd.toJson());
  });

  test('fields that are missing, null or unknown are tolerated', () {
    final resume = ResumeData.fromJson({
      'name': 'Asha',
      'email': null,
      'education': null,
      'experience': [
        {'company': 'Acme', 'future': true},
      ],
      'future': {'a': 1},
    });
    expect(resume.name, 'Asha');
    expect(resume.email, '');
    expect(resume.education, isEmpty);
    expect(resume.experience.single.company, 'Acme');
    expect(resume.experience.single.role, '');
  });

  test('an entry is empty only when all of it is blank', () {
    expect(const Experience(company: ' ', role: '\n').isEmpty, isTrue);
    expect(const Experience(description: 'x').isEmpty, isFalse);
    expect(const Education(year: '2025').isEmpty, isFalse);
    expect(const Project().isEmpty, isTrue);
    expect(const Certification(issuer: 'I').isEmpty, isFalse);
    expect(const LanguageSkill(level: 'Fluent').isEmpty, isFalse);
  });
}
