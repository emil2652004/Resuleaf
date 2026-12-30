import 'package:flutter/foundation.dart';
import 'package:mobile/features/ai/ai_service.dart';
import 'package:mobile/features/resume_builder/resume_model.dart';

/// Stands in for the backend in tests.
class FakeAiService implements AiService {
  /// Set to make the next requests fail with this message.
  String? failure;
  bool limitReached = false;
  final List<String> calls = [];

  @override
  final ValueNotifier<AiUsage?> usage = ValueNotifier(null);

  Future<T> _answer<T>(String call, T value) async {
    calls.add(call);
    await null; // Like the network, never answers at once.
    if (failure != null) {
      throw AiFailure(failure!, limitReached: limitReached);
    }
    usage.value = AiUsage(used: calls.length, limit: 10);
    return value;
  }

  @override
  Future<String> improveSummary({
    required String summary,
    required String skills,
    required List<Experience> experience,
  }) => _answer('summary $summary', 'Better summary ${calls.length + 1}');

  @override
  Future<String> improveBullets(Experience experience) =>
      _answer('bullets ${experience.description}', 'Better bullets');

  @override
  Future<TailorSuggestion> tailor(ResumeData resume, String jobDescription) =>
      _answer(
        'tailor ${resume.title}',
        const TailorSuggestion(
          summary: 'Tailored summary',
          skills: ['SQL'],
          missingSkills: ['Kafka'],
        ),
      );

  @override
  Future<AtsReport> atsScore(ResumeData resume, String jobDescription) =>
      _answer(
        'ats ${resume.title}',
        const AtsReport(
          score: 72,
          matchedKeywords: ['SQL', 'Node.js'],
          missingKeywords: ['Kafka', 'Kubernetes'],
          warnings: ['Add a phone number.'],
          fixes: ['Mention SQL in your summary.', 'Add numbers to your work.'],
        ),
      );

  @override
  Future<ResumeData> parseResume(Uint8List file) => _answer(
    'parse ${file.length}',
    ResumeData.fromJson({
      'title': 'Ravi’s resume',
      'name': 'Ravi',
      'email': 'ravi@example.com',
      'phone': '9876543210',
      'skills': 'Dart',
    }),
  );

  @override
  Future<void> refreshPlan() async {}

  @override
  void dispose() {}
}
