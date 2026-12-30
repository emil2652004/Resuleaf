import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/features/resume_builder/resume_model.dart';
import 'package:mobile/features/resumes/synced_resume_repository.dart';
import 'package:mobile/main.dart';

import 'accessibility_test.dart' show loadFonts;
import 'fake_ai_service.dart';
import 'fake_auth_service.dart';
import 'memory_repository.dart';

class _Syncing extends MemoryRepository implements SyncingRepository {
  _Syncing(super.resumes);

  bool offline = true;

  @override
  Future<SyncResult> sync() async => SyncResult(failed: offline);
}

void main() {
  setUpAll(loadFonts);

  Future<void> open(
    WidgetTester tester,
    MemoryRepository repository, {
    Size size = const Size(400, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ResumeAIApp(
        auth: FakeAuthService(signedIn: true),
        repositoryFor: (_) => repository,
        createAi: FakeAiService.new,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tab(WidgetTester tester, String name) async {
    await tester.tap(
      find
          .descendant(of: find.byType(NavigationBar), matching: find.text(name))
          .first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a long list scrolls from the newest to the oldest', (
    tester,
  ) async {
    await open(
      tester,
      MemoryRepository([
        for (var i = 1; i <= 60; i++)
          resumeNamed('CV $i', updatedAt: DateTime.utc(2026, 1, 1, 0, i)),
      ]),
    );
    await tab(tester, 'Resumes');
    expect(find.text('CV 60'), findsOneWidget);
    expect(find.text('CV 1'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('CV 1'),
      600,
      scrollable: find
          .descendant(
            of: find.byType(RefreshIndicator),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('CV 1'), findsOneWidget);
  });

  testWidgets('storage that fails is reported and can be retried', (
    tester,
  ) async {
    final repository = MemoryRepository([resumeNamed('Backend')])
      ..failing = true;
    await open(tester, repository);
    await tab(tester, 'Resumes');
    expect(find.text('Could not load your resumes'), findsOneWidget);
    expect(find.text('No resumes yet'), findsNothing);

    repository.failing = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Backend'), findsOneWidget);
  });

  testWidgets('a delete that fails says so and keeps the row', (tester) async {
    final repository = MemoryRepository([resumeNamed('Backend')]);
    await open(tester, repository);
    await tab(tester, 'Resumes');
    repository.failing = true;
    await tester.tap(find.byTooltip('Resume actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not update'), findsOneWidget);
    expect(find.text('Backend'), findsOneWidget);
  });

  testWidgets('offline, resumes stay usable and a retry clears the notice', (
    tester,
  ) async {
    final repository = _Syncing([resumeNamed('Backend')]);
    await open(tester, repository);
    await tab(tester, 'Resumes');
    expect(find.textContaining('Not synced'), findsOneWidget);
    expect(find.text('Backend'), findsOneWidget);

    repository.offline = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Not synced'), findsNothing);
  });

  testWidgets('an unknown template and a very long title still show', (
    tester,
  ) async {
    await open(
      tester,
      MemoryRepository([
        resumeNamed('Very long title ' * 30).copyWith(templateIndex: 99),
        resumeNamed('Old').copyWith(templateIndex: -1),
      ]),
    );
    await tab(tester, 'Resumes');
    expect(find.textContaining(resumeTemplates.last), findsOneWidget);
    expect(find.textContaining(resumeTemplates.first), findsOneWidget);
  });

  // An overflow fails the test by itself.
  for (final (name, size) in const [
    ('small phone', Size(320, 480)),
    ('phone on its side', Size(780, 360)),
    ('tablet', Size(1280, 800)),
  ]) {
    testWidgets('every tab and the form fit a $name', (tester) async {
      await open(
        tester,
        MemoryRepository([resumeNamed('Backend')]),
        size: size,
      );
      for (final name in ['Resumes', 'AI Tools', 'Profile', 'Home']) {
        await tab(tester, name);
      }
      final create = find.text('Create Resume');
      await tester.ensureVisible(create);
      await tester.pumpAndSettle();
      await tester.tap(create);
      await tester.pumpAndSettle();
      expect(find.text('Full Name'), findsOneWidget);
      await tester.ensureVisible(find.text('Save Resume'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Resume'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Please enter Full Name'));
    });
  }
}
