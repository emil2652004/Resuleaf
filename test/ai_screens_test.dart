import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/features/ai/ai_prefs.dart';
import 'package:mobile/features/ai/ai_service.dart';
import 'package:mobile/features/ai/upload_screen.dart';
import 'package:mobile/features/billing/billing_service.dart';
import 'package:mobile/features/resumes/resume_list_notifier.dart';
import 'package:mobile/main.dart';
import 'package:provider/provider.dart';

import 'fake_ai_service.dart';
import 'fake_auth_service.dart';
import 'memory_repository.dart';

const job = 'We look for a developer who knows SQL, Kafka and Kubernetes.';

void main() {
  late FakeAiService ai;
  late MemoryRepository repository;

  setUp(() {
    ai = FakeAiService();
    repository = MemoryRepository([
      resumeNamed('Backend')
          .copyWith(summary: 'My summary', skills: 'Git, SQL'),
    ]);
  });

  Future<void> openTool(WidgetTester tester, String tool) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ResumeAIApp(
        auth: FakeAuthService(signedIn: true),
        repositoryFor: (_) => repository,
        createAi: () => ai,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('AI Tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tool).last);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder summaryField() => find.widgetWithText(
    TextFormField,
    'Write a short professional introduction',
  );
  String summaryText(WidgetTester tester) =>
      tester.widget<TextFormField>(summaryField()).controller!.text;

  testWidgets('nothing is sent before the privacy notice is accepted', (
    tester,
  ) async {
    await openTool(tester, 'AI Writer');
    await tap(tester, find.text('Improve with AI').first);
    expect(find.textContaining('Google Gemini'), findsOneWidget);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(ai.calls, isEmpty);
    expect(find.text('AI suggestion'), findsNothing);
  });

  testWidgets('a suggestion can be retried, accepted and undone', (
    tester,
  ) async {
    await openTool(tester, 'AI Writer');
    await tap(tester, find.text('Improve with AI').first);
    await tester.tap(find.text('Agree and continue'));
    await tester.pumpAndSettle();

    expect(find.text('Better summary 1'), findsOneWidget);
    expect(find.text('Your text'), findsOneWidget);
    expect(summaryText(tester), 'My summary');

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(summaryText(tester), 'Better summary 2');

    await tap(tester, find.text('Undo'));
    expect(summaryText(tester), 'My summary');
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('a failed suggestion shows why and changes nothing', (
    tester,
  ) async {
    ai.failure = 'The AI is busy.';
    await openTool(tester, 'AI Writer');
    await tap(tester, find.text('Improve with AI').first);
    await tester.tap(find.text('Agree and continue'));
    await tester.pumpAndSettle();

    expect(find.text('The AI is busy.'), findsOneWidget);
    expect(find.text('Accept'), findsNothing);
    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(summaryText(tester), 'My summary');
  });

  testWidgets('an empty job description is not sent to the AI', (tester) async {
    await openTool(tester, 'AI Writer');
    await tap(tester, find.text('Improve with AI').last);
    expect(find.text('Write what you did in this job first.'), findsOneWidget);
    expect(ai.calls, isEmpty);
  });

  testWidgets('undo stays with its own job when another is removed', (
    tester,
  ) async {
    await openTool(tester, 'AI Writer');
    await tap(tester, find.text('Add Experience'));
    final descriptions = find.widgetWithText(
      TextFormField,
      'Responsibilities and achievements',
    );
    await tester.enterText(descriptions.at(0), 'First job');
    await tester.enterText(descriptions.at(1), 'Second job');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Improve with AI').last);
    await tester.tap(find.text('Agree and continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();

    await tap(tester, find.byIcon(Icons.delete_outline).first);
    expect(descriptions, findsOneWidget);
    await tap(tester, find.text('Undo'));
    expect(
      tester.widget<TextFormField>(descriptions).controller!.text,
      'Second job',
    );
  });

  testWidgets('the ATS checker shows a full report and counts it', (
    tester,
  ) async {
    await openTool(tester, 'ATS Checker');
    await tap(tester, find.text('Check my resume'));
    expect(find.text('Paste the full job description'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Job description'),
      job,
    );
    await tap(tester, find.text('Check my resume'));
    await tester.tap(find.text('Agree and continue'));
    await tester.pumpAndSettle();

    expect(ai.calls, ['ats Backend']);
    expect(find.text('72'), findsOneWidget);
    expect(find.text('Kubernetes'), findsOneWidget);
    expect(find.text('Node.js'), findsOneWidget);
    expect(find.text('Add a phone number.'), findsOneWidget);
    expect(find.text('Mention SQL in your summary.'), findsOneWidget);
    expect(find.text('1 of 10 AI uses this month'), findsOneWidget);
    final context = tester.element(find.text('72'));
    expect(context.read<AiPrefs>().atsCount, 1);

    // The job carries over, so it is not pasted twice.
    await tap(tester, find.text('Tailor my resume to this job'));
    expect(find.text('Job Tailoring'), findsOneWidget);
    expect(find.text(job), findsOneWidget);
  });

  testWidgets('tailoring saves a reviewed copy and keeps the original', (
    tester,
  ) async {
    final original = repository.stored.values.single;
    await openTool(tester, 'Job Tailoring');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Job description'),
      job,
    );
    await tap(tester, find.text('Suggest changes'));
    await tester.tap(find.text('Agree and continue'));
    await tester.pumpAndSettle();
    expect(find.text('Kafka'), findsOneWidget);

    await tap(tester, find.text('Review and save'));
    expect(find.text('Review Resume'), findsOneWidget);
    expect(repository.stored, hasLength(1));

    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pump();
    expect(repository.stored, hasLength(2));
    expect(repository.stored[original.id]!.summary, 'My summary');
    final copy = repository.stored.values.last;
    expect(copy.title, 'Backend (tailored)');
    expect(copy.summary, 'Tailored summary');
    expect(copy.skills, 'SQL, Git');
  });

  group('upload', () {
    Future<void> openUpload(
      WidgetTester tester,
      Future<Uint8List?> Function() pick,
    ) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => ResumeListNotifier(repository)..load(),
            ),
            ChangeNotifierProvider(create: (_) => AiPrefs('u')..acceptNotice()),
            Provider<AiService>.value(value: ai),
            ChangeNotifierProvider<BillingService>(create: (_) => NoBilling()),
          ],
          child: MaterialApp(home: UploadScreen(pick: pick)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose a file'));
      await tester.pumpAndSettle();
    }

    testWidgets('fills the form, saves only on Save and keeps the draft', (
      tester,
    ) async {
      await openUpload(tester, () async => Uint8List(3));
      expect(find.text('Review Resume'), findsOneWidget);
      expect(find.text('ravi@example.com'), findsOneWidget);
      expect(repository.stored, hasLength(1));

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(repository.stored, hasLength(1));

      await tester.tap(find.text('Review the imported resume'));
      await tester.pumpAndSettle();
      expect(ai.calls, ['parse 3']);
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pump();
      expect(repository.stored.values.last.name, 'Ravi');
    });

    testWidgets('picking nothing or a bad file sends nothing', (tester) async {
      await openUpload(tester, () async => null);
      expect(find.text('Choose a file'), findsOneWidget);
      expect(ai.calls, isEmpty);

      await tester.pumpWidget(const SizedBox());
      await openUpload(tester, () async => throw const AiFailure('Too large.'));
      expect(find.text('Too large.'), findsOneWidget);
      expect(ai.calls, isEmpty);
    });
  });
}
