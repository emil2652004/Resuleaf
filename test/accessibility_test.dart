import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/features/onboarding/onboarding.dart';
import 'package:mobile/main.dart';
import 'package:mobile/ui.dart';

import 'fake_ai_service.dart';
import 'fake_auth_service.dart';
import 'fake_billing_service.dart';
import 'memory_repository.dart';

/// Set SCREENS_OUT to a folder to keep pictures of the screens.
final String? outputFolder = Platform.environment['SCREENS_OUT'];

/// The usual test font draws every letter as a wide square, which would
/// overflow where real text does not.
Future<void> loadFonts() async {
  for (final (family, files) in [
    ('Roboto', ['NotoSans-Regular.ttf', 'NotoSans-Bold.ttf']),
  ]) {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = File('assets/fonts/$file').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
  // Only for the pictures; without it icons are drawn as empty squares.
  final icons = File(
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
    'material_fonts/materialicons-regular.otf',
  );
  if (outputFolder != null && icons.existsSync()) {
    final bytes = icons.readAsBytesSync();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }
}

/// Every screen, on a narrow phone. An overflow fails the test by itself.
void main() {
  final picture = GlobalKey();

  setUpAll(loadFonts);

  test('the colors of the app are readable on each other', () {
    double contrast(Color a, Color b) {
      final one = a.computeLuminance() + 0.05,
          two = b.computeLuminance() + 0.05;
      return one > two ? one / two : two / one;
    }

    for (final behind in [appBackground, appSurface, appField]) {
      for (final text in [
        appMuted,
        appBlue,
        appLink,
        appPurple,
        appGreen,
        appAmber,
        Colors.redAccent,
      ]) {
        expect(contrast(text, behind), greaterThanOrEqualTo(4.5));
      }
    }
    expect(contrast(appBackground, appBlue), greaterThanOrEqualTo(4.5));
    for (final behind in appGradient.colors) {
      expect(contrast(appOnGradient, behind), greaterThanOrEqualTo(4.5));
    }
  });

  for (final scale in [1.0, 2.0]) {
    Future<void> check(WidgetTester tester, String name) async {
      final folder = outputFolder;
      if (folder != null) {
        await tester.runAsync(() async {
          final boundary =
              picture.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$folder/$name-$scale.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        });
      }
      expect(tester.takeException(), isNull, reason: name);
      for (final guideline in [
        androidTapTargetGuideline,
        labeledTapTargetGuideline,
        // Reads the colors off the picture, which small letters are too thin
        // for. The colors are the same at every size.
        if (scale > 1) textContrastGuideline,
      ]) {
        await expectLater(tester, meetsGuideline(guideline), reason: name);
      }
    }

    Future<void> start(
      WidgetTester tester, {
      bool signedIn = true,
      Onboarding? onboarding,
    }) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        RepaintBoundary(
          key: picture,
          child: ResumeAIApp(
            auth: FakeAuthService(signedIn: signedIn),
            repositoryFor: (_) => MemoryRepository([
              resumeNamed('Backend developer')
                  .copyWith(summary: 'My summary', skills: 'Git, SQL'),
            ]),
            createAi: FakeAiService.new,
            createBilling: FakeBilling.new,
            onboarding: onboarding,
          ),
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

    Future<void> scroll(WidgetTester tester) async {
      await tester.drag(
        find.byType(Scrollable).hitTestable().first,
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('signed-out screens at text size $scale', (tester) async {
      final handle = tester.ensureSemantics();
      await start(
        tester,
        signedIn: false,
        onboarding: Onboarding(pending: true),
      );
      await check(tester, 'introduction');
      await tap(tester, find.text('Skip'));
      await check(tester, 'welcome');
      await tap(tester, find.text('Get started'));
      await check(tester, 'register');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, find.text('I already have an account'));
      await check(tester, 'login');
      handle.dispose();
    });

    testWidgets('tabs and settings at text size $scale', (tester) async {
      final handle = tester.ensureSemantics();
      await start(tester);
      await check(tester, 'home');
      await scroll(tester);
      await check(tester, 'home-2');
      await scroll(tester);
      await check(tester, 'home-3');
      final bar = find.byType(NavigationBar);
      for (final tab in ['Resumes', 'AI Tools', 'Profile']) {
        await tap(
          tester,
          find.descendant(of: bar, matching: find.text(tab)).first,
        );
        await check(tester, 'tab-$tab');
      }
      await tap(tester, find.text('Free plan'));
      await check(tester, 'pro');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, find.text('Settings'));
      await check(tester, 'settings');
      handle.dispose();
    });

    testWidgets('builder and AI screens at text size $scale', (tester) async {
      final handle = tester.ensureSemantics();
      await start(tester);
      await tap(tester, find.text('AI Writer'));
      for (var i = 1; i <= 5; i++) {
        await check(tester, 'builder-$i');
        await scroll(tester);
      }
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tap(tester, find.text('ATS Checker'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Job description'),
        'We look for a developer who knows SQL, Kafka and Kubernetes.',
      );
      await tap(tester, find.text('Check my resume'));
      await check(tester, 'notice');
      await tap(tester, find.text('Agree and continue'));
      await check(tester, 'ats');
      await scroll(tester);
      await check(tester, 'ats-2');
      await tap(tester, find.text('Tailor my resume to this job'));
      await tap(tester, find.text('Suggest changes'));
      await scroll(tester);
      await check(tester, 'tailor');
      handle.dispose();
    });
  }
}
