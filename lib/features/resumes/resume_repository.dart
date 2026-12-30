import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../resume_builder/resume_model.dart';

/// Where resumes are stored. Later phases add a cloud implementation.
abstract class ResumeRepository {
  /// All stored resumes, most recently updated first.
  Future<List<ResumeData>> list();

  Future<ResumeData?> get(String id);

  /// Creates the resume, or replaces the stored one with the same id.
  Future<void> save(ResumeData resume);

  Future<void> delete(String id);

  /// Removes every resume of this account, for account deletion.
  Future<void> deleteAll();
}

/// Stores each resume as a JSON file on the device, in a folder per account.
class LocalResumeRepository implements ResumeRepository {
  LocalResumeRepository({
    required this.userId,
    Future<Directory> Function()? baseDirectory,
  }) : _baseDirectory = baseDirectory ?? getApplicationDocumentsDirectory;

  final String userId;
  final Future<Directory> Function() _baseDirectory;

  /// Writes run one at a time so two saves never touch the same file at once.
  Future<void> _lastWrite = Future.value();

  Future<Directory>? _opened;

  Future<Directory> _folder() => _opened ??= _open();

  /// Resumes saved before there were accounts sit directly in `resumes`. The
  /// first account to sign in on the device takes them over.
  Future<Directory> _open() async {
    final base = await _baseDirectory();
    final root = Directory('${base.path}/resumes');
    final folder = await Directory('${root.path}/$userId')
        .create(recursive: true);
    for (final entity in await root.list().toList()) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      final name = entity.uri.pathSegments.last;
      await entity.rename('${folder.path}/$name');
    }
    return folder;
  }

  Future<File> _file(String id) async =>
      File('${(await _folder()).path}/$id.json');

  Future<void> _queued(Future<void> Function() write) {
    final result = _lastWrite.then((_) => write());
    // A failed write must not block the ones after it.
    _lastWrite = result.catchError((_) {});
    return result;
  }

  Future<ResumeData?> _read(File file) async {
    try {
      final json = jsonDecode(await file.readAsString());
      return ResumeData.fromJson(json as Map<String, dynamic>);
    } catch (_) {
      // An unreadable file is left on disk and does not hide the others.
      return null;
    }
  }

  @override
  Future<List<ResumeData>> list() async {
    await _lastWrite;
    final resumes = <ResumeData>[];
    await for (final entity in (await _folder()).list()) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      final resume = await _read(entity);
      if (resume != null) resumes.add(resume);
    }
    return resumes..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  @override
  Future<ResumeData?> get(String id) async {
    await _lastWrite;
    final file = await _file(id);
    return await file.exists() ? _read(file) : null;
  }

  @override
  Future<void> save(ResumeData resume) => _queued(() async {
    final file = await _file(resume.id);
    // Write beside the file, then swap, so a crash cannot leave half a resume.
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(jsonEncode(resume.toJson()), flush: true);
    await temporary.rename(file.path);
  });

  @override
  Future<void> delete(String id) => _queued(() async {
    final file = await _file(id);
    if (await file.exists()) await file.delete();
  });

  @override
  Future<void> deleteAll() => _queued(() async {
    await (await _folder()).delete(recursive: true);
    _opened = null;
  });
}
