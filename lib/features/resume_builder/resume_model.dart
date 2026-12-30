class ResumeData {
  final String name, email, phone, location, linkedin, summary, skills;
  final List<Map<String, String>> education, experience;
  final List<Map<String, String>> projects, certifications, languages;

  ResumeData({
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
  });
}