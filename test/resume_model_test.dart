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
  education: const [Education(institution: 'MIT', degree: 'BSc', year: '2025')],
  experience: const [
    Experience(company: 'Acme', role: 'Dev', description: 'Built things'),
  ],
  projects: const [Project(title: 'App', link: 'x.dev', description: 'd')],
  certifications: const [Certification(name: 'C', issuer: 'I', year: '2024')],
  languages: const [LanguageSkill(name: 'English', level: 'Fluent')],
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
}
