import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_service.dart';
import '../resume_builder/resume_model.dart';
import 'ai_service.dart';

/// Where the backend runs, from config/supabase.json. Empty turns AI off.
const aiApiUrl = String.fromEnvironment('API_URL');

/// Calls the server in backend/.
class HttpAiService implements AiService {
  HttpAiService({
    required this.baseUrl,
    required this.accessToken,
    http.Client? client,
    this.timeout = const Duration(seconds: 75),
  }) : _client = client ?? http.Client();

  final String baseUrl;

  /// The token of the signed-in user. May throw [AuthFailure].
  final Future<String?> Function() accessToken;

  /// Longer than the server's own limits, so that its message arrives first.
  final Duration timeout;

  final http.Client _client;
  final _usage = ValueNotifier<AiUsage?>(null);
  bool _disposed = false;

  @override
  ValueListenable<AiUsage?> get usage => _usage;

  @override
  Future<String> improveSummary({
    required String summary,
    required String skills,
    required List<Experience> experience,
  }) => _post('ai/improve-summary', {
    'summary': summary,
    'skills': skills,
    'experience': [
      for (final e in experience)
        if (!e.isEmpty) e.toJson(),
    ],
  }, (json) => json['suggestion'] as String);

  @override
  Future<String> improveBullets(Experience experience) => _post(
    'ai/improve-bullets',
    experience.toJson(),
    (json) => json['suggestion'] as String,
  );

  @override
  Future<TailorSuggestion> tailor(ResumeData resume, String jobDescription) =>
      _post(
        'ai/tailor',
        {'resume': _content(resume), 'jobDescription': jobDescription},
        (json) => TailorSuggestion(
          summary: json['summary'] as String,
          skills: _strings(json['skills']),
          missingSkills: _strings(json['missingSkills']),
        ),
      );

  @override
  Future<AtsReport> atsScore(ResumeData resume, String jobDescription) => _post(
    'ai/ats-score',
    {
      'resume': _content(resume),
      'jobDescription': jobDescription,
      // Only checked by our own server, which does not pass them to the AI.
      'contact': {'email': resume.email, 'phone': resume.phone},
    },
    (json) => AtsReport(
      score: (json['score'] as num).round().clamp(0, 100),
      matchedKeywords: _strings(json['matchedKeywords']),
      missingKeywords: _strings(json['missingKeywords']),
      warnings: _strings(json['warnings']),
      fixes: _strings(json['fixes']),
    ),
  );

  @override
  Future<ResumeData> parseResume(Uint8List file) => _send(
    () => http.MultipartRequest('POST', _uri('parse/resume'))
      // The server goes by the content, so the real name stays private.
      ..files.add(
        http.MultipartFile.fromBytes('file', file, filename: 'resume'),
      ),
    (json) {
      final fields = json['resume'] as Map<String, dynamic>;
      final name = (fields['name'] as String? ?? '').trim();
      return ResumeData.fromJson({
        ...fields,
        'title': name.isEmpty ? 'Imported resume' : '$name’s resume',
      });
    },
  );

  @override
  Future<void> refreshPlan() =>
      _post<void>('billing/sync', const {}, (json) => json['plan'] as String);

  /// What the AI may see: no name, contact details or link. The custom section
  /// stays out too, because it may hold the details of references.
  Map<String, dynamic> _content(ResumeData resume) {
    const sections = {
      'summary',
      'skills',
      'education',
      'experience',
      'projects',
      'certifications',
      'languages',
      'jobTitle',
      'awards',
      'volunteering',
    };
    return resume.toJson()..removeWhere((key, _) => !sections.contains(key));
  }

  List<String> _strings(Object? value) => (value as List).cast<String>();

  Uri _uri(String path) =>
      Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}/$path');

  Future<T> _post<T>(
    String path,
    Map<String, dynamic> body,
    T Function(Map<String, dynamic>) read,
  ) => _send(
    () => http.Request('POST', _uri(path))
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode(body),
    read,
  );

  Future<T> _send<T>(
    http.BaseRequest Function() build,
    T Function(Map<String, dynamic>) read,
  ) async {
    _checkAddress();
    final http.Response response;
    try {
      final token = await accessToken();
      if (token == null) throw const AiFailure('Sign in again.');
      final request = build()..headers['Authorization'] = 'Bearer $token';
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on AiFailure {
      rethrow;
    } on AuthFailure catch (e) {
      throw AiFailure(e.message);
    } on TimeoutException {
      throw const AiFailure('This took too long. Try again.');
    } catch (_) {
      throw const AiFailure(
        'Could not reach the AI service. Check your connection.',
      );
    }

    Map<String, dynamic>? json;
    try {
      json =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      // Not from our server, for example a proxy's error page.
    }
    if (response.statusCode != 200) {
      final error = json?['error'];
      final message = error is Map ? error['message'] : null;
      throw AiFailure(
        message is String ? message : _unusable,
        limitReached: error is Map && error['code'] == 'limit_reached',
      );
    }
    try {
      final result = read(json!);
      _readUsage(json['usage']);
      return result;
    } catch (_) {
      throw const AiFailure(_unusable);
    }
  }

  void _checkAddress() {
    final uri = Uri.tryParse(baseUrl);
    if (uri == null || uri.host.isEmpty) {
      throw const AiFailure('AI features are not set up in this version.');
    }
    // Resumes and tokens must not cross a network unencrypted. The exceptions
    // are the computer the app is developed on.
    const local = {'localhost', '127.0.0.1', '10.0.2.2'};
    if (uri.scheme != 'https' && !local.contains(uri.host)) {
      throw const AiFailure('The AI service address must use https.');
    }
  }

  void _readUsage(Object? value) {
    if (_disposed || value is! Map) return;
    final used = value['used'], limit = value['limit'];
    if (used is int && limit is int) {
      _usage.value = AiUsage(used: used, limit: limit);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _client.close();
    _usage.dispose();
  }
}

const _unusable = 'The AI service gave no usable answer. Try again later.';
