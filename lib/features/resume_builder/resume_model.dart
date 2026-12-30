import 'package:uuid/uuid.dart';

/// Template names, indexed by [ResumeData.templateIndex].
///
/// Resumes store the index, so new templates go at the end.
const List<String> resumeTemplates = [
  'Professional',
  'Modern Blue',
  'Minimal',
  'Executive',
  'Slate',
  'Timeline',
  'Coral',
  'Emerald',
];

/// The first templates are free. The ones after them need Pro.
const int freeTemplateCount = 3;

bool isProTemplate(int index) => index >= freeTemplateCount;

class Education {
  final String institution, degree, year;

  const Education({this.institution = '', this.degree = '', this.year = ''});

  factory Education.fromJson(Map<String, dynamic> json) => Education(
    institution: json['institution'] as String? ?? '',
    degree: json['degree'] as String? ?? '',
    year: json['year'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'institution': institution,
    'degree': degree,
    'year': year,
  };

  bool get isEmpty => _allBlank([institution, degree, year]);
}

class Experience {
  final String company, role, description;

  const Experience({this.company = '', this.role = '', this.description = ''});

  factory Experience.fromJson(Map<String, dynamic> json) => Experience(
    company: json['company'] as String? ?? '',
    role: json['role'] as String? ?? '',
    description: json['description'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'company': company,
    'role': role,
    'description': description,
  };

  bool get isEmpty => _allBlank([company, role, description]);
}

class Project {
  final String title, link, description;

  const Project({this.title = '', this.link = '', this.description = ''});

  factory Project.fromJson(Map<String, dynamic> json) => Project(
    title: json['title'] as String? ?? '',
    link: json['link'] as String? ?? '',
    description: json['description'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'link': link,
    'description': description,
  };

  bool get isEmpty => _allBlank([title, link, description]);
}

class Certification {
  final String name, issuer, year;

  const Certification({this.name = '', this.issuer = '', this.year = ''});

  factory Certification.fromJson(Map<String, dynamic> json) => Certification(
    name: json['name'] as String? ?? '',
    issuer: json['issuer'] as String? ?? '',
    year: json['year'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'issuer': issuer,
    'year': year,
  };

  bool get isEmpty => _allBlank([name, issuer, year]);
}

class LanguageSkill {
  final String name, level;

  const LanguageSkill({this.name = '', this.level = ''});

  factory LanguageSkill.fromJson(Map<String, dynamic> json) => LanguageSkill(
    name: json['name'] as String? ?? '',
    level: json['level'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {'name': name, 'level': level};

  bool get isEmpty => _allBlank([name, level]);
}

class ResumeData {
  static const String defaultTitle = 'Untitled resume';

  final String id, title;
  final DateTime createdAt, updatedAt;
  final int templateIndex;

  final String name, email, phone, location, linkedin, summary, skills;
  final List<Education> education;
  final List<Experience> experience;
  final List<Project> projects;
  final List<Certification> certifications;
  final List<LanguageSkill> languages;

  /// A new resume gets a fresh [id] and the current time (UTC) unless given.
  ResumeData({
    String? id,
    this.title = defaultTitle,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.templateIndex = 0,
    required this.name,
    required this.email,
    required this.phone,
    required this.location,
    required this.linkedin,
    required this.summary,
    required this.skills,
    required this.education,
    required this.experience,
    this.projects = const [],
    this.certifications = const [],
    this.languages = const [],
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now().toUtc(),
       updatedAt = updatedAt ?? createdAt ?? DateTime.now().toUtc();

  factory ResumeData.fromJson(Map<String, dynamic> json) => ResumeData(
    id: json['id'] as String?,
    title: json['title'] as String? ?? defaultTitle,
    createdAt: _date(json['createdAt']),
    updatedAt: _date(json['updatedAt']),
    templateIndex: json['templateIndex'] as int? ?? 0,
    name: json['name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    location: json['location'] as String? ?? '',
    linkedin: json['linkedin'] as String? ?? '',
    summary: json['summary'] as String? ?? '',
    skills: json['skills'] as String? ?? '',
    education: _list(json['education'], Education.fromJson),
    experience: _list(json['experience'], Experience.fromJson),
    projects: _list(json['projects'], Project.fromJson),
    certifications: _list(json['certifications'], Certification.fromJson),
    languages: _list(json['languages'], LanguageSkill.fromJson),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'templateIndex': templateIndex,
    'name': name,
    'email': email,
    'phone': phone,
    'location': location,
    'linkedin': linkedin,
    'summary': summary,
    'skills': skills,
    'education': education.map((e) => e.toJson()).toList(),
    'experience': experience.map((e) => e.toJson()).toList(),
    'projects': projects.map((e) => e.toJson()).toList(),
    'certifications': certifications.map((e) => e.toJson()).toList(),
    'languages': languages.map((e) => e.toJson()).toList(),
  };

  ResumeData copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? templateIndex,
    String? name,
    String? email,
    String? phone,
    String? location,
    String? linkedin,
    String? summary,
    String? skills,
    List<Education>? education,
    List<Experience>? experience,
    List<Project>? projects,
    List<Certification>? certifications,
    List<LanguageSkill>? languages,
  }) => ResumeData(
    id: id ?? this.id,
    title: title ?? this.title,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    templateIndex: templateIndex ?? this.templateIndex,
    name: name ?? this.name,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    location: location ?? this.location,
    linkedin: linkedin ?? this.linkedin,
    summary: summary ?? this.summary,
    skills: skills ?? this.skills,
    education: education ?? this.education,
    experience: experience ?? this.experience,
    projects: projects ?? this.projects,
    certifications: certifications ?? this.certifications,
    languages: languages ?? this.languages,
  );
}

bool _allBlank(List<String> values) => values.every((v) => v.trim().isEmpty);

DateTime? _date(Object? value) =>
    value is String ? DateTime.parse(value) : null;

List<T> _list<T>(Object? value, T Function(Map<String, dynamic>) fromJson) => [
  for (final item in value as List<dynamic>? ?? const [])
    fromJson(item as Map<String, dynamic>),
];
