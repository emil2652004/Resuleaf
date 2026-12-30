import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/features/billing/billing_service.dart';
import 'package:mobile/main.dart';

import 'fake_ai_service.dart';
import 'fake_auth_service.dart';
import 'fake_billing_service.dart';
import 'memory_repository.dart';

void main() {
  late MemoryRepository repository;
  late FakeAiService ai;

  Future<void> start(
    WidgetTester tester,
    BillingService billing, {
    int resumes = 2,
  }) async {
    ai = FakeAiService();
    repository = MemoryRepository([
      for (var i = 1; i <= resumes; i++) resumeNamed('Resume $i'),
    ]);
    await tester.pumpWidget(
      ResumeAIApp(
        auth: FakeAuthService(signedIn: true),
        repositoryFor: (_) => repository,
        createAi: () => ai,
        createBilling: () => billing,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  final create = find.text('Create Resume');
  final form = find.text('Save Resume');
  final offer = find.textContaining('The free plan has room for 2');

  testWidgets('the second resume is free, the third needs Pro', (tester) async {
    await start(tester, FakeBilling(), resumes: 1);
    await tap(tester, create);
    expect(form, findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await start(tester, FakeBilling());
    await tap(tester, create);
    expect(offer, findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(form, findsNothing);
  });

  testWidgets('buying Pro goes on, once the screen is closed', (tester) async {
    await start(tester, FakeBilling());
    await tap(tester, create);
    await tap(tester, find.textContaining('Monthly'));
    expect(find.text('You have Pro'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(form, findsOneWidget);
  });

  testWidgets('Pro, and builds without payments, have no limit', (
    tester,
  ) async {
    for (final billing in [FakeBilling(isPro: true), NoBilling()]) {
      await start(tester, billing, resumes: 5);
      await tap(tester, create);
      expect(form, findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('existing resumes stay editable over the limit', (tester) async {
    await start(tester, FakeBilling(), resumes: 3);
    await tap(tester, find.text('Resumes'));
    await tap(tester, find.byTooltip('Resume actions').first);
    await tap(tester, find.text('Edit'));
    expect(find.text('Edit Resume'), findsOneWidget);
  });

  testWidgets('duplicating counts as a new resume', (tester) async {
    await start(tester, FakeBilling());
    await tap(tester, find.text('Resumes'));
    await tap(tester, find.byTooltip('Resume actions').first);
    await tap(tester, find.text('Duplicate'));
    expect(offer, findsOneWidget);
    expect(repository.stored, hasLength(2));
  });

  testWidgets('an upload is stopped before it costs an AI use', (tester) async {
    await start(tester, FakeBilling());
    await tap(tester, find.text('Upload Resume'));
    await tap(tester, find.text('Choose a file'));
    expect(offer, findsOneWidget);
    expect(ai.calls, isEmpty);
  });

  testWidgets('only the plans that renew are said to renew', (tester) async {
    await start(tester, FakeBilling()..hasLifetime = true);
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Free plan'));
    expect(
      find.textContaining('Monthly and Yearly: renews automatically'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Lifetime: One payment. It does not renew.'),
      findsOneWidget,
    );
  });

  testWidgets('without a lifetime plan the terms name no plan', (tester) async {
    await start(tester, FakeBilling());
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Free plan'));
    expect(find.textContaining('Renews automatically'), findsOneWidget);
    expect(find.textContaining('One payment'), findsNothing);
  });

  testWidgets('cancelled, failed and missing purchases change nothing', (
    tester,
  ) async {
    final billing = FakeBilling()..cancels = true;
    await start(tester, billing);
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Free plan'));
    await tap(tester, find.textContaining('Yearly'));
    expect(find.text('Apply to more jobs'), findsOneWidget);

    billing.failure = 'The store could not do that.';
    await tap(tester, find.textContaining('Yearly'));
    expect(find.text(billing.failure!), findsOneWidget);

    await tap(tester, find.text('Restore purchases'));
    expect(find.textContaining('No earlier purchase'), findsOneWidget);
    billing.hasEarlierPurchase = true;
    await tap(tester, find.text('Restore purchases'));
    expect(find.text('You have Pro'), findsOneWidget);
  });

  testWidgets('running out of AI uses offers Pro', (tester) async {
    await start(tester, FakeBilling(), resumes: 1);
    ai
      ..failure = 'You have used all 10 AI uses.'
      ..limitReached = true;
    await tap(tester, find.text('ATS Checker'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Job description'),
      'We look for a developer who knows SQL, Kafka and Kubernetes.',
    );
    await tap(tester, find.text('Check my resume'));
    await tap(tester, find.text('Agree and continue'));
    await tap(tester, find.text('See Pro'));
    expect(find.text('Apply to more jobs'), findsOneWidget);
  });

  testWidgets('deleting the account warns about the subscription', (
    tester,
  ) async {
    await start(tester, FakeBilling(isPro: true));
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Delete account'));
    expect(find.textContaining('does not cancel'), findsOneWidget);
  });
}
