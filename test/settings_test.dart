import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/features/onboarding/onboarding.dart';
import 'package:mobile/main.dart';

import 'fake_ai_service.dart';
import 'fake_auth_service.dart';
import 'memory_repository.dart';

void main() {
  testWidgets('the introduction comes once, before the welcome screen', (
    tester,
  ) async {
    final auth = FakeAuthService();
    final onboarding = Onboarding(pending: true);
    await tester.pumpWidget(ResumeAIApp(auth: auth, onboarding: onboarding));
    await tester.pumpAndSettle();
    expect(find.text('Build your resume'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Match the job'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('I already have an account'), findsOneWidget);
    expect(onboarding.value, isFalse);
  });

  testWidgets('AI consent can be given and withdrawn in the settings', (
    tester,
  ) async {
    await tester.pumpWidget(
      ResumeAIApp(
        auth: FakeAuthService(signedIn: true),
        repositoryFor: (_) => MemoryRepository(),
        createAi: FakeAiService.new,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    bool allowed() => tester.widget<Switch>(find.byType(Switch)).value;
    expect(allowed(), isFalse);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(allowed(), isFalse);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agree and continue'));
    await tester.pumpAndSettle();
    expect(allowed(), isTrue);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(allowed(), isFalse);
  });

  testWidgets('a resume can be started from a template', (tester) async {
    final repository = MemoryRepository();
    await tester.pumpWidget(
      ResumeAIApp(
        auth: FakeAuthService(signedIn: true),
        repositoryFor: (_) => repository,
        createAi: FakeAiService.new,
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Templates'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Templates'));
    // The preview renders a PDF and never settles in a test.
    Future<void> wait() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait();
    await tester.tap(find.text('Minimal'));
    await wait();
    await tester.tap(find.text('Use Minimal'));
    await wait();
    for (final (label, text) in [
      ('Full Name', 'Asha'),
      ('Email Address', 'asha@example.com'),
      ('Phone Number', '5550100'),
    ]) {
      await tester.enterText(find.widgetWithText(TextFormField, label), text);
    }
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pump();
    expect(repository.stored.values.single.templateIndex, 2);
  });
}
