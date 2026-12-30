import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/features/auth/auth_service.dart';
import 'package:mobile/features/auth/supabase_auth_service.dart';
import 'package:mobile/features/resumes/cloud_resume_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'memory_repository.dart';

void main() {
  late List<http.Request> sent;

  SupabaseClient client(
    Object? Function(http.Request) answer, [
    int status = 200,
  ]) {
    sent = [];
    final client = SupabaseClient(
      'https://project.example.com',
      'sb_publishable_test',
      httpClient: MockClient((request) async {
        sent.add(request);
        return http.Response(
          jsonEncode(answer(request)),
          status,
          headers: {'content-type': 'application/json; charset=utf-8'},
          request: request,
        );
      }),
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    addTearDown(client.dispose);
    return client;
  }

  group('the resumes table', () {
    SupabaseResumeRepository repository(SupabaseClient client) =>
        SupabaseResumeRepository(client, userId: 'asha-id');

    test('reads resumes and deletions, and skips a damaged row', () async {
      final good = resumeNamed('Backend', updatedAt: DateTime.utc(2026, 5));
      final snapshot = await repository(
        client(
          (_) => [
            {'id': good.id, 'data': good.toJson(), 'deleted_at': null},
            {
              'id': 'bad',
              'data': {'title': 5},
              'deleted_at': null,
            },
            {
              'id': 'gone',
              'data': <String, dynamic>{},
              'updated_at': '2026-05-02T10:00:00+05:30',
              'deleted_at': '2026-05-02T10:00:00+05:30',
            },
          ],
        ),
      ).snapshot();

      expect(snapshot.resumes.single.toJson(), good.toJson());
      expect(snapshot.deleted, {'gone': DateTime.utc(2026, 5, 2, 4, 30)});
      expect(sent.single.url.queryParameters['user_id'], 'eq.asha-id');
    });

    test('a save writes the row of this account', () async {
      final resume = resumeNamed('Backend').copyWith(templateIndex: 2);
      await repository(client((_) => null, 201)).save(resume);

      final row = jsonDecode(sent.single.body) as Map<String, dynamic>;
      expect(row['id'], resume.id);
      expect(row['user_id'], 'asha-id');
      expect(row['template_index'], 2);
      expect(row['data'], jsonDecode(jsonEncode(resume.toJson())));
      expect(row['deleted_at'], isNull);
    });

    test('a deletion empties the row but keeps when it happened', () async {
      final at = DateTime.utc(2026, 5, 2);
      await repository(client((_) => null, 201)).delete('id', at: at);

      final row = jsonDecode(sent.single.body) as Map<String, dynamic>;
      expect(row['data'], isEmpty);
      expect(row['title'], '');
      expect(row['updated_at'], at.toIso8601String());
      expect(row['deleted_at'], at.toIso8601String());
    });

    test('removing everything is limited to this account', () async {
      await repository(client((_) => null)).deleteAll();
      expect(sent.single.method, 'DELETE');
      expect(sent.single.url.queryParameters, {'user_id': 'eq.asha-id'});
    });

    test('a refusal by the server is not taken for success', () async {
      final refused = repository(
        client((_) => {'code': '42501', 'message': 'row-level security'}, 403),
      );
      await expectLater(
        refused.save(resumeNamed('Backend')),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(refused.snapshot(), throwsA(isA<PostgrestException>()));
    });
  });

  group('sign-in', () {
    SupabaseAuthService service(SupabaseClient client) {
      final service = SupabaseAuthService(client);
      addTearDown(service.dispose);
      return service;
    }

    Matcher failsWith(String text) => throwsA(
      isA<AuthFailure>().having((e) => e.message, 'message', contains(text)),
    );

    test('known errors are explained in plain words', () {
      String describe(String? code) =>
          describeAuthError(AuthException('raw', code: code));

      expect(describe('invalid_credentials'), 'Wrong email or password.');
      expect(describe('email_not_confirmed'), contains('Confirm your email'));
      expect(describe('user_already_exists'), contains('already exists'));
      expect(describe('email_exists'), contains('already exists'));
      expect(describe('weak_password'), contains('too weak'));
      expect(describe('over_request_rate_limit'), contains('Wait'));
      expect(describe('something_new'), 'raw');
      expect(
        describeAuthError(AuthRetryableFetchException()),
        contains('connection'),
      );
    });

    test('a wrong password does not sign in', () async {
      final auth = service(
        client(
          (_) => {'error_code': 'invalid_credentials', 'msg': 'Invalid'},
          400,
        ),
      );
      await expectLater(
        auth.signIn('asha@example.com', 'wrong'),
        failsWith('Wrong email or password.'),
      );
      expect(auth.user, isNull);
      expect(await auth.accessToken(), isNull);
    });

    test('being offline is explained', () async {
      final auth = service(
        client((_) => throw http.ClientException('no network')),
      );
      await expectLater(
        auth.signIn('asha@example.com', 'secret'),
        failsWith('Check your connection'),
      );
      await expectLater(
        auth.deleteAccount(),
        failsWith('Check your connection'),
      );
    });

    test('a refused account deletion hides the database error', () async {
      final auth = service(
        client((_) => {'code': 'P0001', 'message': 'not signed in'}, 400),
      );
      await expectLater(auth.deleteAccount(), failsWith('Try again later'));
      expect(sent.single.url.path, endsWith('/rpc/delete_account'));
    });
  });
}
