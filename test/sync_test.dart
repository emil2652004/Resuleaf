import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/resume_builder/resume_model.dart';
import 'package:mobile/features/resumes/cloud_resume_repository.dart';
import 'package:mobile/features/resumes/resume_list_notifier.dart';
import 'package:mobile/features/resumes/resume_repository.dart';
import 'package:mobile/features/resumes/synced_resume_repository.dart';

import 'memory_repository.dart';

/// Stands in for the Supabase table, including its last-write-wins trigger.
class FakeCloud extends CloudResumeRepository {
  final Map<String, ResumeData> stored = {};
  final Map<String, DateTime> deleted = {};
  bool offline = false;
  int writes = 0;

  /// Runs while a download is under way.
  Future<void> Function()? duringSnapshot;

  void _check() {
    if (offline) throw Exception('offline');
  }

  DateTime? _time(String id) => stored[id]?.updatedAt ?? deleted[id];

  @override
  Future<CloudSnapshot> snapshot() async {
    _check();
    final result = CloudSnapshot(
      resumes: [...stored.values],
      deleted: {...deleted},
    );
    await duringSnapshot?.call();
    return result;
  }

  @override
  Future<void> save(ResumeData resume) async {
    _check();
    writes++;
    if (_time(resume.id)?.isAfter(resume.updatedAt) ?? false) return;
    deleted.remove(resume.id);
    stored[resume.id] = resume;
  }

  @override
  Future<void> delete(String id, {DateTime? at}) async {
    _check();
    writes++;
    final time = at ?? DateTime.now().toUtc();
    if (_time(id)?.isAfter(time) ?? false) return;
    stored.remove(id);
    deleted[id] = time;
  }

  @override
  Future<void> deleteAll() async => stored.clear();
}

void main() {
  late Directory directory;
  late FakeCloud cloud;

  /// One phone signed in to the account.
  SyncedResumeRepository device(String name) => SyncedResumeRepository(
    local: LocalResumeRepository(
      userId: 'asha',
      baseDirectory: () =>
          Directory('${directory.path}/$name').create(recursive: true),
    ),
    cloud: cloud,
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('sync_test');
    cloud = FakeCloud();
  });
  tearDown(() => directory.delete(recursive: true));

  Future<List<String>> titles(ResumeRepository repository) async => [
    for (final r in await repository.list()) r.title,
  ];

  test('a resume made on one device appears on the other', () async {
    final a = device('a'), b = device('b');
    final resume = resumeNamed('Backend');
    await a.save(resume);
    await a.sync();

    final result = await b.sync();

    expect(result.updated.single.toJson(), resume.toJson());
    expect(await titles(b), ['Backend']);
  });

  test('the version updated last wins, whoever syncs first', () async {
    final a = device('a'), b = device('b');
    final resume = resumeNamed('Start', updatedAt: DateTime.utc(2026, 1, 1));
    final older = resume.copyWith(
      title: 'Older',
      updatedAt: DateTime.utc(2026, 2, 1),
    );
    final newer = resume.copyWith(
      title: 'Newer',
      updatedAt: DateTime.utc(2026, 3, 1),
    );
    await a.save(newer);
    await b.save(older);

    await a.sync();
    await b.sync();
    await a.sync();

    expect(await titles(a), ['Newer']);
    expect(await titles(b), ['Newer']);
    expect(cloud.stored.values.single.title, 'Newer');
  });

  test('a deletion reaches the other device and stays deleted', () async {
    final a = device('a'), b = device('b');
    final resume = resumeNamed('Gone', updatedAt: DateTime.utc(2026, 1, 1));
    await a.save(resume);
    await a.sync();
    await b.sync();

    await a.delete(resume.id);
    await a.sync();
    final result = await b.sync();
    await a.sync();

    expect(result.removed.keys, [resume.id]);
    expect(await a.list(), isEmpty);
    expect(await b.list(), isEmpty);
    expect(cloud.stored, isEmpty);
  });

  test('an edit made after a deletion brings the resume back', () async {
    final a = device('a'), b = device('b');
    final resume = resumeNamed('Start', updatedAt: DateTime.utc(2026, 1, 1));
    await a.save(resume);
    await a.sync();
    await b.sync();

    await a.delete(resume.id);
    await b.save(
      resume.copyWith(
        title: 'Edited later',
        updatedAt: DateTime.now().toUtc().add(const Duration(minutes: 1)),
      ),
    );
    await b.sync();
    await a.sync();

    expect(await titles(a), ['Edited later']);
    expect(await titles(b), ['Edited later']);
  });

  test('changes made offline are sent later', () async {
    final a = device('a');
    final kept = resumeNamed('Kept'), dropped = resumeNamed('Dropped');
    await a.save(dropped);
    await a.sync();

    cloud.offline = true;
    await a.save(kept);
    await a.delete(dropped.id);
    expect((await a.sync()).failed, isTrue);
    expect(await titles(a), ['Kept']);

    cloud.offline = false;
    expect((await a.sync()).failed, isFalse);
    expect(cloud.stored.values.map((r) => r.title), ['Kept']);
    expect(cloud.deleted.keys, [dropped.id]);
  });

  test('nothing is sent again when nothing changed', () async {
    final a = device('a');
    final resume = resumeNamed('One');
    await a.save(resume);
    await a.save(resumeNamed('Two'));
    await a.delete(resume.id);
    await a.sync();
    final writes = cloud.writes;

    await a.sync();

    expect(cloud.writes, writes);
  });

  test('a deletion during a download is not undone by it', () async {
    final a = device('a');
    final resume = resumeNamed('Gone', updatedAt: DateTime.utc(2026, 1, 1));
    await cloud.save(resume);
    cloud.duringSnapshot = () => a.delete(resume.id);

    await a.sync();

    expect(await a.list(), isEmpty);
  });

  test('deleting the account is not undone by a running sync', () async {
    final a = device('a');
    await cloud.save(resumeNamed('Cloud copy'));

    final running = a.sync();
    await a.deleteAll();
    await running;

    expect(await a.list(), isEmpty);
  });

  test('the list shows what a sync brings, and reports failure', () async {
    await cloud.save(resumeNamed('From elsewhere'));
    final notifier = ResumeListNotifier(device('a'));

    await notifier.load();
    await notifier.sync();
    expect(notifier.resumes.map((r) => r.title), ['From elsewhere']);
    expect(notifier.syncFailed, isFalse);

    cloud.offline = true;
    await notifier.save(resumeNamed('Offline'));
    await notifier.sync();
    expect(notifier.syncFailed, isTrue);
    expect(notifier.resumes, hasLength(2));
    notifier.dispose();
  });
}
