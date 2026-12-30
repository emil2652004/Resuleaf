import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/main.dart';

import 'fake_auth_service.dart';
import 'memory_repository.dart';

ResumeAIApp signedInApp(MemoryRepository repository) => ResumeAIApp(
  auth: FakeAuthService(signedIn: true),
  repositoryFor: (_) => repository,
);

void main() {
  Future<void> openResumesTab(
    WidgetTester tester,
    MemoryRepository repository,
  ) async {
    await tester.pumpWidget(signedInApp(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resumes'));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String action) async {
    await tester.tap(find.byTooltip('Resume actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  testWidgets('dashboard displays resume creation action', (tester) async {
    await tester.pumpWidget(signedInApp(MemoryRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Your next opportunity\nstarts here.'), findsOneWidget);
    expect(find.text('Create Resume'), findsOneWidget);
    expect(find.text('No resumes yet'), findsOneWidget);
  });

  testWidgets('dashboard shows stored resumes instead of the empty state', (
    tester,
  ) async {
    await tester.pumpWidget(
      signedInApp(MemoryRepository([resumeNamed('Backend')])),
    );
    await tester.pumpAndSettle();

    expect(find.text('Backend'), findsOneWidget);
    expect(find.text('No resumes yet'), findsNothing);
  });

  testWidgets('delete asks first', (tester) async {
    final repository = MemoryRepository([resumeNamed('Backend')]);
    await openResumesTab(tester, repository);

    await choose(tester, 'Delete');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.stored, hasLength(1));

    await choose(tester, 'Delete');
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(repository.stored, isEmpty);
    expect(find.text('No resumes yet'), findsOneWidget);
  });

  testWidgets('swiping a row deletes it after confirming', (tester) async {
    final repository = MemoryRepository([resumeNamed('Backend')]);
    await openResumesTab(tester, repository);

    await tester.drag(find.byType(Dismissible), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(repository.stored, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rename updates the list', (tester) async {
    final repository = MemoryRepository([resumeNamed('Backend')]);
    await openResumesTab(tester, repository);

    await choose(tester, 'Rename');
    await tester.enterText(find.byType(TextFormField), 'Frontend');
    await tester.tap(find.widgetWithText(TextButton, 'Rename'));
    await tester.pumpAndSettle();

    expect(find.text('Frontend'), findsOneWidget);
    expect(repository.stored.values.single.title, 'Frontend');
  });

  testWidgets('edit pre-fills the form and updates the same resume', (
    tester,
  ) async {
    final original = resumeNamed('Backend').copyWith(templateIndex: 2);
    final repository = MemoryRepository([original]);
    await openResumesTab(tester, repository);

    await choose(tester, 'Edit');
    expect(find.text('Edit Resume'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Asha'),
      'Asha K',
    );
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    // The preview that follows renders a PDF and never settles in a test.
    await tester.pump();

    final saved = repository.stored.values.single;
    expect(saved.id, original.id);
    expect(saved.name, 'Asha K');
    expect(saved.email, original.email);
    expect(saved.title, 'Backend');
    expect(saved.templateIndex, 2);
    expect(saved.createdAt, original.createdAt);
  });

  testWidgets('screen readers can find print and share', (tester) async {
    final handle = tester.ensureSemantics();
    await openResumesTab(tester, MemoryRepository([resumeNamed('Backend')]));
    await tester.tap(find.text('Backend'));
    // The preview renders a PDF and never settles in a test.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.bySemanticsLabel('Print'), findsOneWidget);
    expect(find.bySemanticsLabel('Share PDF'), findsOneWidget);
    handle.dispose();
  });
}
