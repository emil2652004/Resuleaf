import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/resumes/resume_list_notifier.dart';

import 'memory_repository.dart';

void main() {
  final original = resumeNamed('Original', updatedAt: DateTime.utc(2026));

  Future<(ResumeListNotifier, MemoryRepository)> loaded() async {
    final repository = MemoryRepository([original]);
    final notifier = ResumeListNotifier(repository);
    await notifier.load();
    return (notifier, repository);
  }

  test('duplicate makes a separate copy', () async {
    final (notifier, repository) = await loaded();

    await notifier.duplicate(original.id);

    expect(notifier.resumes.map((r) => r.title), [
      'Original (copy)',
      'Original',
    ]);
    expect(repository.stored, hasLength(2));
  });

  test('rename and template changes are stored and dated', () async {
    final (notifier, repository) = await loaded();

    await notifier.rename(original.id, '  Design roles ');
    await notifier.setTemplate(original.id, 2);
    await notifier.rename(original.id, '   ');

    final stored = repository.stored[original.id]!;
    expect(stored.title, 'Design roles');
    expect(stored.templateIndex, 2);
    expect(stored.updatedAt.isAfter(original.updatedAt), isTrue);
  });

  test('a failed delete puts the resume back', () async {
    final (notifier, repository) = await loaded();
    repository.failing = true;

    await expectLater(notifier.delete(original.id), throwsException);

    expect(notifier.resumes.single.id, original.id);
  });

  test('a failed load is reported and can be retried', () async {
    final repository = MemoryRepository([original])..failing = true;
    final notifier = ResumeListNotifier(repository);

    await notifier.load();
    expect(notifier.loadFailed, isTrue);

    repository.failing = false;
    await notifier.load();
    expect(notifier.loadFailed, isFalse);
    expect(notifier.resumes, hasLength(1));
  });
}
