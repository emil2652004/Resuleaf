import 'package:mobile/features/resume_builder/resume_model.dart';
import 'package:mobile/features/resumes/resume_repository.dart';

/// Stands in for device storage in tests.
class MemoryRepository implements ResumeRepository {
  MemoryRepository([List<ResumeData> resumes = const []]) {
    for (final resume in resumes) {
      stored[resume.id] = resume;
    }
  }

  final Map<String, ResumeData> stored = {};
  bool failing = false;

  void _check() {
    if (failing) throw Exception('storage unavailable');
  }

  @override
  Future<List<ResumeData>> list() async {
    _check();
    return stored.values.toList();
  }

  @override
  Future<ResumeData?> get(String id) async => stored[id];

  @override
  Future<void> save(ResumeData resume) async {
    _check();
    stored[resume.id] = resume;
  }

  @override
  Future<void> delete(String id) async {
    _check();
    stored.remove(id);
  }

  @override
  Future<void> deleteAll() async {
    _check();
    stored.clear();
  }
}

ResumeData resumeNamed(String title, {DateTime? updatedAt}) =>
    ResumeData.fromJson({
      'title': title,
      'name': 'Asha',
      'email': 'asha@example.com',
      'phone': '12345',
      'updatedAt': ?updatedAt?.toIso8601String(),
    });
