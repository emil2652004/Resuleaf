import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/brand.dart';
import 'package:mobile/features/splash/splash_screen.dart';

void main() {
  var taps = 0;
  var starts = 0;

  Widget app() => SplashScreen(
    child: MaterialApp(
      home: _Home(onStart: () => starts++, onTap: () => taps++),
    ),
  );
  setUp(() => taps = starts = 0);

  final logo = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is LogoPainter,
  );

  testWidgets('plays once over the app, then goes away', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump(const Duration(seconds: 1));
    expect(logo, findsOneWidget);
    expect(starts, 1);

    await tester.pumpAndSettle();
    expect(logo, findsNothing);
    // The app below was kept, not started again.
    expect(starts, 1);
    await tester.tap(find.text('Go'));
    expect(taps, 1);
  });

  testWidgets('a tap skips it without reaching the app', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tapAt(tester.getCenter(find.text('Go')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    expect(taps, 0);
    expect(logo, findsNothing);
  });

  void leave(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  void comeBack(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  testWidgets('plays again when the app is reopened', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    leave(tester);
    comeBack(tester);
    await tester.pump();
    expect(logo, findsOneWidget);

    await tester.pumpAndSettle();
    expect(logo, findsNothing);
    // The app was kept as it was.
    expect(starts, 1);
  });

  testWidgets('does not play for a dialog or notification shade', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(logo, findsNothing);
  });

  testWidgets('is left out when animations are turned off', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(app());

    expect(logo, findsNothing);
    expect(find.text('Go'), findsOneWidget);
  });

  // Last, as the few seconds after a visit count as part of it.
  testWidgets('does not play after a visit to the file picker', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    final picked = Completer<void>();
    final visit = SplashScreen.withoutReplay(() => picked.future);
    leave(tester);
    comeBack(tester);
    await tester.pump();
    expect(logo, findsNothing);

    picked.complete();
    await visit;
  });
}

class _Home extends StatefulWidget {
  const _Home({required this.onStart, required this.onTap});

  final VoidCallback onStart, onTap;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  @override
  void initState() {
    super.initState();
    widget.onStart();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: TextButton(onPressed: widget.onTap, child: const Text('Go')),
  );
}
