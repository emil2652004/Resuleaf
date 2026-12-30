import 'package:flutter/foundation.dart';

import '../resume_builder/resume_model.dart';

/// A failed AI request, with a message that can be shown to the user.
class AiFailure implements Exception {
  const AiFailure(this.message, {this.limitReached = false});

  final String message;

  /// This month's AI uses are gone.
  final bool limitReached;

  @override
  String toString() => message;
}

/// How many of this month's AI uses are gone.
class AiUsage {
  const AiUsage({required this.used, required this.limit});

  final int used, limit;
}

class TailorSuggestion {
  const TailorSuggestion({
    required this.summary,
    required this.skills,
    required this.missingSkills,
  });

  final String summary;

  /// Skills the resume already has that matter for the job, best first.
  final List<String> skills;

  /// Skills the job asks for that the resume does not show.
  final List<String> missingSkills;
}

class AtsReport {
  const AtsReport({
    required this.score,
    required this.matchedKeywords,
    required this.missingKeywords,
    required this.warnings,
    required this.fixes,
  });

  /// 0 to 100.
  final int score;
  final List<String> matchedKeywords, missingKeywords, warnings, fixes;
}

/// The AI features. Every method but [refreshPlan] counts as one AI use. All
/// throw [AiFailure].
abstract class AiService {
  /// Null until the first answer since the app started.
  ValueListenable<AiUsage?> get usage;

  /// Works from skills and experience alone if [summary] is empty.
  Future<String> improveSummary({
    required String summary,
    required String skills,
    required List<Experience> experience,
  });

  /// Returns one bullet point per line.
  Future<String> improveBullets(Experience experience);

  Future<TailorSuggestion> tailor(ResumeData resume, String jobDescription);

  Future<AtsReport> atsScore(ResumeData resume, String jobDescription);

  /// Reads a PDF or DOCX file into a new resume, which is not saved yet.
  Future<ResumeData> parseResume(Uint8List file);

  /// Has the backend check what the user paid for, and updates [usage].
  Future<void> refreshPlan();

  void dispose();
}

/// [suggested] first, then the [current] skills it left out, so that applying
/// a suggestion never loses a skill. Both the result and [current] are
/// separated by commas.
String mergeSkills(List<String> suggested, String current) {
  final seen = <String>{};
  return [...suggested, ...current.split(RegExp(r'[,\n]'))]
      .map((skill) => skill.trim())
      .where((skill) => skill.isNotEmpty && seen.add(skill.toLowerCase()))
      .join(', ');
}
