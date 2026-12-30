import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/resumes/resume_repository.dart';

import 'memory_repository.dart';

void main() {
  late Directory directory;

  /// A new instance each time, as after restarting the app.
  LocalResumeRepository open() =>
      LocalResumeRepository(baseDirectory: () async => directory);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('resume_test');
  });
  tearDown(() => directory.delete(recursive: true));

  test('saved resumes are there after reopening, newest first', () async {
    final older = resumeNamed('Older', updatedAt: DateTime.utc(2026, 1, 1));
    final newer = resumeNamed('Newer', updatedAt: DateTime.utc(2026, 2, 1));
    await open().save(older);
    await open().save(newer);

    final listed = await open().list();

    expect(listed.map((r) => r.title), ['Newer', 'Older']);
    expect((await open().get(older.id))!.toJson(), older.toJson());
  });

  test('saving again replaces, and delete removes', () async {
    final repository = open();
    final resume = resumeNamed('First');
    await repository.save(resume);
    await repository.save(resume.copyWith(title: 'Second'));

    expect((await repository.list()).single.title, 'Second');

    await repository.delete(resume.id);
    expect(await repository.list(), isEmpty);
    expect(await repository.get(resume.id), isNull);
  });

  test('saves made without waiting all finish in order', () async {
    final repository = open();
    final resume = resumeNamed('Start');

    await Future.wait([
      for (var i = 0; i < 20; i++)
        repository.save(resume.copyWith(title: 'Edit $i')),
    ]);

    expect((await open().list()).single.title, 'Edit 19');
  });

  test('a damaged file does not hide the other resumes', () async {
    await open().save(resumeNamed('Good'));
    final damaged = File('${directory.path}/resumes/broken.json');
    await damaged.writeAsString('{not json');

    expect((await open().list()).map((r) => r.title), ['Good']);
    expect(damaged.existsSync(), isTrue);
  });
}
