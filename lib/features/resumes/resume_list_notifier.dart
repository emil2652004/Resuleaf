import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../resume_builder/resume_model.dart';
import 'resume_repository.dart';
import 'synced_resume_repository.dart';

/// The app's list of resumes, kept in step with the [ResumeRepository].
///
/// The changing methods throw if storage fails, so the screen can say so.
class ResumeListNotifier extends ChangeNotifier {
  ResumeListNotifier(this._repository);

  final ResumeRepository _repository;

  List<ResumeData> _resumes = [];
  bool _isLoading = true;
  bool _loadFailed = false;

  int _syncing = 0;
  bool _syncFailed = false;
  bool _disposed = false;

  /// Most recently updated first.
  List<ResumeData> get resumes => List.unmodifiable(_resumes);
  bool get isLoading => _isLoading;
  bool get loadFailed => _loadFailed;
  bool get isSyncing => _syncing > 0;

  /// True if the last sync left something behind.
  bool get syncFailed => _syncFailed;

  /// Brings the list up to date with the cloud, if there is one. Never throws.
  Future<void> sync() async {
    final repository = _repository;
    if (repository is! SyncingRepository || _disposed) return;

    _syncing++;
    notifyListeners();
    SyncResult result;
    try {
      result = await repository.sync();
    } catch (_) {
      result = const SyncResult(failed: true);
    }
    _syncing--;
    _syncFailed = result.failed;

    // Applied one by one: the list may have changed while the sync ran.
    for (final resume in result.updated) {
      final here = _find(resume.id);
      if (here != null && !resume.updatedAt.isAfter(here.updatedAt)) continue;
      _resumes = [resume, ..._resumes.where((r) => r.id != resume.id)];
    }
    _resumes = [
      for (final resume in _resumes)
        if (result.removed[resume.id]?.isBefore(resume.updatedAt) ?? true)
          resume,
    ];
    _sort();
    notifyListeners();
  }

  @override
  void notifyListeners() {
    // A sync can finish after sign-out has thrown this list away.
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    _isLoading = true;
    _loadFailed = false;
    notifyListeners();
    try {
      final stored = await _repository.list();
      // Keep anything saved while the list was still loading.
      final added = {for (final r in _resumes) r.id};
      _resumes = [..._resumes, ...stored.where((r) => !added.contains(r.id))];
      _sort();
    } catch (_) {
      _loadFailed = true;
    }
    _isLoading = false;
    notifyListeners();
    unawaited(sync());
  }

  /// Adds or replaces [resume] and marks it as updated now.
  ///
  /// The list changes first, so typed content survives a failed write for as
  /// long as the app stays open.
  Future<void> save(ResumeData resume) async {
    final stamped = resume.copyWith(updatedAt: DateTime.now().toUtc());
    _resumes = [stamped, ..._resumes.where((r) => r.id != stamped.id)];
    _sort();
    notifyListeners();
    await _repository.save(stamped);
    unawaited(sync());
  }

  Future<void> rename(String id, String title) async {
    final resume = _find(id);
    final trimmed = title.trim();
    if (resume == null || trimmed.isEmpty || trimmed == resume.title) return;
    await save(resume.copyWith(title: trimmed));
  }

  Future<void> setTemplate(String id, int templateIndex) async {
    final resume = _find(id);
    if (resume == null || resume.templateIndex == templateIndex) return;
    await save(resume.copyWith(templateIndex: templateIndex));
  }

  Future<void> duplicate(String id) async {
    final resume = _find(id);
    if (resume == null) return;
    await save(
      resume.copyWith(
        id: const Uuid().v4(),
        title: '${resume.title} (copy)',
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<void> delete(String id) async {
    final resume = _find(id);
    if (resume == null) return;
    // Removed before the await: a swiped row must leave the list at once.
    _resumes = _resumes.where((r) => r.id != id).toList();
    notifyListeners();
    try {
      await _repository.delete(id);
    } catch (_) {
      _resumes = [..._resumes, resume];
      _sort();
      notifyListeners();
      rethrow;
    }
    unawaited(sync());
  }

  Future<void> deleteAll() async {
    await _repository.deleteAll();
    _resumes = [];
    notifyListeners();
  }

  ResumeData? _find(String id) {
    for (final resume in _resumes) {
      if (resume.id == id) return resume;
    }
    return null;
  }

  void _sort() {
    _resumes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }
}
