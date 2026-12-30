import '../resume_builder/resume_model.dart';
import 'cloud_resume_repository.dart';
import 'resume_repository.dart';

/// What a sync changed on this device.
class SyncResult {
  const SyncResult({
    this.updated = const [],
    this.removed = const {},
    this.failed = false,
  });

  /// Resumes that arrived from the cloud.
  final List<ResumeData> updated;

  /// Resumes deleted on another device: id to time of deletion.
  final Map<String, DateTime> removed;

  /// True if something could not be synced. The next sync tries again.
  final bool failed;
}

abstract class SyncingRepository implements ResumeRepository {
  Future<SyncResult> sync();
}

/// Local-first: every read and write uses the device, and [sync] brings the
/// device and the cloud together. The version updated last wins, and a deletion
/// counts as an update.
class SyncedResumeRepository implements SyncingRepository {
  SyncedResumeRepository({required this.local, required this.cloud});

  final LocalResumeRepository local;
  final CloudResumeRepository cloud;

  Future<SyncResult>? _running;
  bool _closed = false;

  @override
  Future<List<ResumeData>> list() => local.list();

  @override
  Future<ResumeData?> get(String id) => local.get(id);

  @override
  Future<void> save(ResumeData resume) => local.save(resume);

  @override
  Future<void> delete(String id) => local.delete(id);

  /// For account deletion: the server has removed the cloud copies already.
  @override
  Future<void> deleteAll() async {
    _closed = true;
    await _running;
    await local.deleteAll();
  }

  /// Only one runs at a time. A call during a sync gets a fresh one after it.
  @override
  Future<SyncResult> sync() {
    final previous = _running;
    final next = previous == null ? _sync() : previous.then((_) => _sync());
    _running = next;
    return next.whenComplete(() {
      if (identical(_running, next)) _running = null;
    });
  }

  Future<SyncResult> _sync() async {
    final updated = <ResumeData>[];
    final removed = <String, DateTime>{};
    var failed = false;

    Future<void> attempt(Future<void> Function() step) async {
      if (_closed) return;
      try {
        await step();
      } catch (_) {
        // One resume that fails must not hold back the rest.
        failed = true;
      }
    }

    await attempt(() async {
      final snapshot = await cloud.snapshot();
      // Read after the download, to include what was saved in the meantime.
      final stored = {for (final r in await local.list()) r.id: r};
      final deletions = await local.pendingDeletions();
      final inCloud = {for (final r in snapshot.resumes) r.id: r};

      for (final remote in snapshot.resumes) {
        final here = stored[remote.id];
        if (here != null && !remote.updatedAt.isAfter(here.updatedAt)) continue;
        await attempt(() async {
          if (await local.saveIfNewer(remote)) updated.add(remote);
        });
      }

      for (final MapEntry(key: id, value: at) in snapshot.deleted.entries) {
        if (!stored.containsKey(id)) continue;
        await attempt(() async {
          if (await local.removeIfNotNewer(id, at)) removed[id] = at;
        });
      }

      for (final here in stored.values) {
        final remote = inCloud[here.id];
        final deletedAt = snapshot.deleted[here.id];
        if (remote != null && !here.updatedAt.isAfter(remote.updatedAt)) {
          continue;
        }
        if (deletedAt != null && !here.updatedAt.isAfter(deletedAt)) continue;
        await attempt(() => cloud.save(here));
      }

      for (final MapEntry(key: id, value: at) in deletions.entries) {
        final remote = inCloud[id];
        await attempt(() async {
          // Edited elsewhere after the deletion: it was downloaded above.
          if (remote == null || !remote.updatedAt.isAfter(at)) {
            await cloud.delete(id, at: at);
          }
          await local.forgetDeletion(id);
        });
      }
    });

    return SyncResult(updated: updated, removed: removed, failed: failed);
  }
}
