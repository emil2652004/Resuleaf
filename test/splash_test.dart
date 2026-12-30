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

  testWidgets('is left out when animations are turned off', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(app());

    expect(logo, findsNothing);
    expect(find.text('Go'), findsOneWidget);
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
