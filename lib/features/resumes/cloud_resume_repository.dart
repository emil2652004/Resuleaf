import 'package:supabase_flutter/supabase_flutter.dart';

import '../resume_builder/resume_model.dart';
import 'resume_repository.dart';

/// Everything the cloud holds for one account.
class CloudSnapshot {
  const CloudSnapshot({this.resumes = const [], this.deleted = const {}});

  final List<ResumeData> resumes;

  /// When each deleted resume was deleted, by id.
  final Map<String, DateTime> deleted;
}

/// Resumes stored online. A write older than what is stored is ignored.
abstract class CloudResumeRepository implements ResumeRepository {
  Future<CloudSnapshot> snapshot();

  /// [at] is when the user deleted it, which may be long before now.
  @override
  Future<void> delete(String id, {DateTime? at});

  @override
  Future<List<ResumeData>> list() async {
    final resumes = (await snapshot()).resumes;
    return [...resumes]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  @override
  Future<ResumeData?> get(String id) async {
    for (final resume in (await snapshot()).resumes) {
      if (resume.id == id) return resume;
    }
    return null;
  }
}

/// The `resumes` table of supabase/schema.sql.
class SupabaseResumeRepository extends CloudResumeRepository {
  SupabaseResumeRepository(this._client, {required this.userId});

  final SupabaseClient _client;
  final String userId;

  static const _table = 'resumes';
  static const _timeout = Duration(seconds: 20);

  @override
  Future<CloudSnapshot> snapshot() async {
    // Row-level security already limits the rows. The filter also keeps a sync
    // that is still running from reading the next account's resumes.
    final rows = await _client
        .from(_table)
        .select('id, data, updated_at, deleted_at')
        .eq('user_id', userId)
        .timeout(_timeout);

    final resumes = <ResumeData>[];
    final deleted = <String, DateTime>{};
    for (final row in rows) {
      final id = row['id'] as String;
      if (row['deleted_at'] != null) {
        deleted[id] = DateTime.parse(row['updated_at'] as String).toUtc();
        continue;
      }
      try {
        resumes.add(ResumeData.fromJson(row['data'] as Map<String, dynamic>));
      } catch (_) {
        // An unreadable row does not stop the others from syncing.
      }
    }
    return CloudSnapshot(resumes: resumes, deleted: deleted);
  }

  @override
  Future<void> save(ResumeData resume) => _client
      .from(_table)
      .upsert({
        'id': resume.id,
        'user_id': userId,
        'title': resume.title,
        'data': resume.toJson(),
        'template_index': resume.templateIndex,
        'created_at': resume.createdAt.toUtc().toIso8601String(),
        'updated_at': resume.updatedAt.toUtc().toIso8601String(),
        'deleted_at': null,
      })
      .timeout(_timeout);

  @override
  Future<void> delete(String id, {DateTime? at}) {
    final time = (at ?? DateTime.now()).toUtc().toIso8601String();
    return _client
        .from(_table)
        .upsert({
          'id': id,
          'user_id': userId,
          'title': '',
          'data': <String, dynamic>{},
          'updated_at': time,
          'deleted_at': time,
        })
        .timeout(_timeout);
  }

  /// Deleting the account removes the rows too, so this is not part of that.
  @override
  Future<void> deleteAll() =>
      _client.from(_table).delete().eq('user_id', userId).timeout(_timeout);
}
