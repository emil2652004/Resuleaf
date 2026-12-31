import 'package:material_ui/material_ui.dart';

import '../../brand.dart';
import '../../ui.dart';

/// Plays the logo's animation over [child] when the app starts, and again each
/// time the user leaves the app and comes back: Android often keeps a closed
/// app in memory, so opening it is not always a new start. The app is already
/// loading, or still as it was, underneath. A tap skips the animation, and
/// people who turned animations off on their device do not get it.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.child});

  final Widget child;

  static int _visits = 0;
  static DateTime? _lastVisit;

  /// Runs [open], which shows a screen of another app, such as the file picker.
  /// Coming back from there is not opening the app, so nothing is played.
  static Future<T> withoutReplay<T>(Future<T> Function() open) async {
    _visits++;
    try {
      return await open();
    } finally {
      _visits--;
      _lastVisit = DateTime.now();
    }
  }

  /// Some calls finish just before the other app covers this one.
  static bool get _isVisiting {
    final last = _lastVisit;
    return _visits > 0 ||
        last != null &&
            DateTime.now().difference(last) < const Duration(seconds: 3);
  }

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const length = 2.4;
  static const fadeStart = 2.1;

  late final controller =
      AnimationController(
        vsync: this,
        upperBound: length,
        duration: const Duration(milliseconds: 2400),
        // Decided below instead: the default would only play it faster.
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((status) {
        if (status.isCompleted) setState(() => done = true);
      });
  late final AppLifecycleListener lifecycle;
  bool started = false;
  bool done = false;

  bool get animationsOff => View.of(context)
      .platformDispatcher
      .accessibilityFeatures
      .disableAnimations;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onHide: rewind, onShow: replay);
  }

  /// Already when the user leaves, so that the app does not flash up before the
  /// animation when they come back.
  void rewind() {
    if (SplashScreen._isVisiting || animationsOff) return;
    controller.value = 0;
    setState(() => done = false);
  }

  void replay() {
    if (!done) controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    if (animationsOff) {
      done = true;
    } else {
      controller.forward();
    }
  }

  @override
  void dispose() {
    lifecycle.dispose();
    controller.dispose();
    super.dispose();
  }

  void skip() {
    if (controller.value < fadeStart) controller.forward(from: fadeStart);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      fit: StackFit.expand,
      children: [
        // The key keeps the app's state when the splash screen goes away.
        KeyedSubtree(key: const ValueKey('app'), child: widget.child),
        if (!done)
          BlockSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: skip,
              child: AnimatedBuilder(
                animation: controller,
                builder: (_, _) => _SplashFrame(seconds: controller.value),
              ),
            ),
          ),
      ],
    ),
  );
}

class _SplashFrame extends StatelessWidget {
  const _SplashFrame({required this.seconds});

  final double seconds;

  double progress(double start, double length) => Curves.easeOutCubic.transform(
    ((seconds - start) / length).clamp(0.0, 1.0),
  );

  @override
  Widget build(BuildContext context) {
    final glow = progress(0, 1.4);
    return Opacity(
      opacity: 1 - progress(_SplashScreenState.fadeStart, 0.3),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: appBackground,
          gradient: RadialGradient(
            center: const Alignment(0, -0.1),
            radius: 0.4 + 0.6 * glow,
            colors: [
              Color.lerp(appBackground, const Color(0xFF20245A), glow)!,
              appBackground,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomPaint(
                size: const Size.square(168),
                painter: LogoPainter(seconds: seconds),
              ),
              const SizedBox(height: 20),
              Semantics(
                label: appName,
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, letter) in appName.split('').indexed)
                      buildLetter(letter, progress(1 + i * 0.045, 0.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildLetter(String letter, double shown) => Transform.translate(
    offset: Offset(0, 16 * (1 - shown)),
    child: Text(
      letter,
      // Part of the picture, so it does not grow with the text size.
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        color: Colors.white.withValues(alpha: shown),
        fontSize: 36,
        fontWeight: FontWeight.bold,
        letterSpacing: -0.5,
      ),
    ),
  );
}
