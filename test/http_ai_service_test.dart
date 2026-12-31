import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/features/ai/ai_service.dart';
import 'package:mobile/features/ai/http_ai_service.dart';
import 'package:mobile/features/auth/auth_service.dart';
import 'package:mobile/features/resume_builder/resume_model.dart';

void main() {
  final resume = ResumeData.fromJson({
    'title': 'Secret title',
    'name': 'Asha Nair',
    'email': 'asha@example.com',
    'phone': '9876543210',
    'location': 'Kochi',
    'linkedin': 'linkedin.com/in/asha',
    'website': 'asha.dev',
    'customText': 'Reference: Ravi, 555 0100',
    'awards': [
      {'title': 'Hackathon winner'},
    ],
    'summary': 'Developer',
    'skills': 'SQL',
  });

  HttpAiService service(
    Future<http.Response> Function(http.Request) handler, {
    String baseUrl = 'https://api.example.com/',
    Future<String?> Function()? accessToken,
    Duration timeout = const Duration(seconds: 5),
  }) => HttpAiService(
    baseUrl: baseUrl,
    accessToken: accessToken ?? () async => 'the-token',
    client: MockClient(handler),
    timeout: timeout,
  );

  http.Response json(Object body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  Future<String> bullets(AiService ai) =>
      ai.improveBullets(const Experience(description: 'Did work'));

  Matcher failsWith(String text) => throwsA(
    isA<AiFailure>().having((e) => e.message, 'message', contains(text)),
  );

  test('sends the token and reads the answer and usage', () async {
    late http.Request sent;
    final ai = service((request) async {
      sent = request;
      return json({
        'suggestion': 'Led résumé work',
        'usage': {'used': 3, 'limit': 10},
      });
    });

    expect(await bullets(ai), 'Led résumé work');
    expect(sent.url.toString(), 'https://api.example.com/ai/improve-bullets');
    expect(sent.headers['Authorization'], 'Bearer the-token');
    expect(ai.usage.value?.used, 3);
    expect(ai.usage.value?.limit, 10);
  });

  test('tailoring sends no name, contact details, location or title', () async {
    late String body;
    final ai = service((request) async {
      body = request.body;
      return json({'summary': 's', 'skills': [], 'missingSkills': []});
    });

    await ai.tailor(resume, 'A job');
    for (final private in [
      resume.name,
      resume.email,
      resume.phone,
      resume.location,
      resume.linkedin,
      resume.website,
      resume.customText,
      resume.title,
    ]) {
      expect(body, isNot(contains(private)));
    }
    expect(body, contains('Developer'));
    expect(body, contains('Hackathon winner'));
  });

  test('an uploaded file becomes a new resume', () async {
    late http.Request sent;
    final ai = service((request) async {
      sent = request;
      return json({
        'resume': {'name': 'Ravi', 'skills': 'Dart', 'experience': []},
      });
    });

    final parsed = await ai.parseResume(Uint8List.fromList([1, 2, 3]));
    expect(parsed.name, 'Ravi');
    expect(parsed.title, 'Ravi’s resume');
    expect(parsed.id, isNotEmpty);
    expect(sent.headers['content-type'], startsWith('multipart/form-data'));
    expect(latin1.decode(sent.bodyBytes), contains('name="file"'));
  });

  test('shows the message of the server', () {
    final ai = service(
      (_) async => json({
        'error': {'code': 'limit_reached', 'message': 'All 10 used.'},
      }, 402),
    );
    expect(bullets(ai), failsWith('All 10 used.'));
    expect(
      bullets(ai),
      throwsA(isA<AiFailure>().having((e) => e.limitReached, 'limit', true)),
    );
  });

  test('checking the plan updates the usage', () async {
    final ai = service(
      (_) async => json({
        'plan': 'pro',
        'usage': {'used': 4, 'limit': 500},
      }),
    );
    await ai.refreshPlan();
    expect(ai.usage.value?.limit, 500);
  });

  test('answers that are not from the server get a general message', () async {
    await expectLater(
      bullets(service((_) async => http.Response('<html>', 502))),
      failsWith('no usable answer'),
    );
    await expectLater(
      bullets(service((_) async => json({'other': 1}))),
      failsWith('no usable answer'),
    );
  });

  test('explains being offline and slow answers', () async {
    await expectLater(
      bullets(service((_) async => throw http.ClientException('no route'))),
      failsWith('Check your connection'),
    );
    await expectLater(
      bullets(
        service(
          (_) => Completer<http.Response>().future,
          timeout: const Duration(milliseconds: 10),
        ),
      ),
      failsWith('too long'),
    );
    await expectLater(
      bullets(
        service(
          (_) async => json({}),
          accessToken: () async => throw const AuthFailure('Offline.'),
        ),
      ),
      failsWith('Offline.'),
    );
  });

  test('sends nothing without a token, an address or https', () async {
    var requests = 0;
    Future<http.Response> count(http.Request _) async {
      requests++;
      return json({'suggestion': 'x'});
    }

    await expectLater(
      bullets(service(count, accessToken: () async => null)),
      failsWith('Sign in'),
    );
    await expectLater(
      bullets(service(count, baseUrl: '')),
      failsWith('not set up'),
    );
    await expectLater(
      bullets(service(count, baseUrl: 'http://192.168.1.5:8080')),
      failsWith('https'),
    );
    expect(requests, 0);

    await bullets(service(count, baseUrl: 'http://localhost:8080'));
    expect(requests, 1);
  });

  test('mergeSkills keeps every skill once, suggested ones first', () {
    expect(
      mergeSkills(['SQL', 'Node.js'], 'Git, sql,\nDocker, '),
      'SQL, Node.js, Git, Docker',
    );
    expect(mergeSkills([], ''), '');
  });
}
