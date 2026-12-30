import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/main.dart';

import 'fake_auth_service.dart';
import 'memory_repository.dart';

void main() {
  late FakeAuthService auth;
  late MemoryRepository repository;

  Future<void> start(WidgetTester tester, {bool signedIn = false}) async {
    auth = FakeAuthService(signedIn: signedIn);
    repository = MemoryRepository([resumeNamed('Backend')]);
    await tester.pumpWidget(
      ResumeAIApp(auth: auth, repositoryFor: (_) => repository),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Finder button(String label) => find.widgetWithText(FilledButton, label);

  testWidgets('signed out users see the welcome screen, not resumes', (
    tester,
  ) async {
    await start(tester);

    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('Backend'), findsNothing);
  });

  testWidgets('sign in validates, shows failures, then opens the dashboard', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('I already have an account'));

    await tap(tester, button('Sign in'));
    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    expect(auth.calls, isEmpty);

    await tester.enterText(field('Email'), ' asha@example.com ');
    await tester.enterText(field('Password'), 'secret');
    auth.failure = 'Wrong email or password.';
    await tap(tester, button('Sign in'));
    expect(find.text('Wrong email or password.'), findsOneWidget);

    auth.failure = null;
    await tap(tester, button('Sign in'));
    expect(auth.calls.last, 'signIn asha@example.com');
    expect(find.text('Backend'), findsOneWidget);
  });

  testWidgets('register checks the passwords and asks to confirm the email', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('Get started'));

    await tester.enterText(field('Email'), 'asha@example.com');
    await tester.enterText(field('Password'), 'short');
    await tester.enterText(field('Confirm password'), 'other');
    await tap(tester, button('Create account'));
    expect(find.text('Use at least 8 characters'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(auth.calls, isEmpty);

    await tester.enterText(field('Password'), 'long enough');
    await tester.enterText(field('Confirm password'), 'long enough');
    await tap(tester, button('Create account'));
    expect(find.text('Check your email'), findsOneWidget);
  });

  testWidgets('forgot password sends a link to the typed email', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('I already have an account'));
    await tester.enterText(field('Email'), 'asha@example.com');
    await tap(tester, find.text('Forgot password?'));

    await tap(tester, button('Send reset link'));

    expect(auth.calls, ['reset asha@example.com']);
    expect(find.text('Check your email'), findsOneWidget);
  });

  testWidgets('a reset link asks for a new password first', (tester) async {
    await start(tester);
    auth.openResetLink();
    await tester.pumpAndSettle();
    expect(find.text('Choose a new password'), findsOneWidget);

    await tester.enterText(field('New password'), 'long enough');
    await tap(tester, button('Save password'));

    expect(find.text('Backend'), findsOneWidget);
  });

  testWidgets('sign out returns to the welcome screen', (tester) async {
    await start(tester, signedIn: true);
    await tap(tester, find.text('Profile'));
    expect(find.text('asha@example.com'), findsOneWidget);

    await tap(tester, find.text('Sign out'));

    expect(find.text('Get started'), findsOneWidget);
    expect(repository.stored, hasLength(1));
  });

  testWidgets('deleting the account removes its resumes', (tester) async {
    await start(tester, signedIn: true);
    await tap(tester, find.text('Profile'));

    await tap(tester, find.text('Delete account'));
    await tap(tester, find.widgetWithText(TextButton, 'Delete account').last);

    expect(auth.calls, ['deleteAccount', 'signOut']);
    expect(repository.stored, isEmpty);
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('a refused account deletion keeps everything', (tester) async {
    await start(tester, signedIn: true);
    await tap(tester, find.text('Profile'));
    auth.failure = 'The server could not do that. Try again later.';

    await tap(tester, find.text('Delete account'));
    await tap(tester, find.widgetWithText(TextButton, 'Delete account').last);

    expect(find.text(auth.failure!), findsOneWidget);
    expect(repository.stored, hasLength(1));
    expect(auth.user, isNotNull);
  });
}
