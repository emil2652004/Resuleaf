import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The name users see. Android has its own copy in AndroidManifest.xml.
const appName = 'Resuleaf';

/// Behind the logo in the app icon.
const logoBackground = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF1C2450), Color(0xFF0A0E20)],
);

/// The app's logo: a stack of resumes with a leaf growing from the front one.
/// The same drawing is in android/app/src/main/res/drawable, for the icon.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const LogoPainter());
}

/// Draws the logo, or a moment of it being put together.
class LogoPainter extends CustomPainter {
  const LogoPainter({this.seconds = double.infinity});

  /// How long the logo has been appearing for. It is complete after
  /// [drawSeconds].
  final double seconds;

  static const drawSeconds = 1.5;

  static const _settle = Cubic(0.2, 0.9, 0.25, 1);
  static const _spring = Cubic(0.3, 1.45, 0.5, 1);

  /// How far a part that starts at [start] has got. A spring goes past 1.
  double _progress(double start, [Curve curve = _settle]) =>
      curve.transform(((seconds - start) / 0.7).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 100 by 100 grid, moved so that the whole is centered.
    canvas
      ..save()
      ..scale(size.width / 100, size.height / 100)
      ..translate(3, -7);

    final rise = _progress(0);
    final slide = 18 * (1 - rise);

    // The page behind turns out from under the front one.
    canvas
      ..save()
      ..translate(44, 88 + slide)
      ..rotate(_radians(-13 + 14 * (1 - _progress(0.2))))
      ..translate(-44, -88);
    _drawPage(canvas, const Rect.fromLTWH(17, 19, 50, 66), const [
      Color(0xFF5A5BE8),
      Color(0xFF6F35D6),
    ], rise);
    canvas
      ..restore()
      ..save()
      ..translate(0, slide);
    _drawPage(canvas, const Rect.fromLTWH(21, 17, 52, 69), const [
      Color(0xFF8EA0FF),
      Color(0xFF7A4DFF),
    ], rise);
    canvas.restore();

    // The photo and the lines of text.
    final white = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawCircle(
      const Offset(35, 32),
      6.5 * _progress(0.4, _spring),
      white,
    );
    for (final (left, top, width, start) in const [
      (46.0, 29.5, 17.0, 0.45),
      (29.0, 46.0, 35.0, 0.55),
      (29.0, 57.0, 20.0, 0.65),
    ]) {
      final written = width * _progress(start);
      if (written == 0) continue;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, written, 5.5),
          const Radius.circular(2.75),
        ),
        white,
      );
    }

    final grown = _progress(0.8, _spring);
    if (grown > 0) {
      canvas
        ..translate(53, 94)
        ..rotate(_radians(42 - 35 * (1 - grown)))
        ..scale(grown);
      _drawLeafHalf(canvas, 1, const [Color(0xFF22C493), Color(0xFF0B8F7C)]);
      _drawLeafHalf(canvas, -1, const [Color(0xFF8DFFD2), Color(0xFF25D39A)]);
    }
    canvas.restore();
  }

  static double _radians(double degrees) => degrees * math.pi / 180;

  static Paint _gradient(Rect bounds, List<Color> colors) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors,
    ).createShader(bounds);

  static void _drawPage(
    Canvas canvas,
    Rect page,
    List<Color> colors,
    double opacity,
  ) => canvas.drawRRect(
    RRect.fromRectAndRadius(page, const Radius.circular(10)),
    _gradient(page, [
      for (final color in colors) color.withValues(alpha: opacity),
    ]),
  );

  /// Half of a leaf that grows upwards from the origin. [side] is -1 for the
  /// left half and 1 for the right.
  static void _drawLeafHalf(Canvas canvas, double side, List<Color> colors) {
    final path = Path()
      ..cubicTo(22.6 * side, -15.7, 22.6 * side, -38.1, 0, -56)
      // The right half reaches under the left one, to leave no gap.
      ..lineTo(side > 0 ? -0.3 : 0, -56)
      ..lineTo(side > 0 ? -0.3 : 0, 0)
      ..close();
    canvas.drawPath(path, _gradient(path.getBounds(), colors));
  }

  @override
  bool shouldRepaint(LogoPainter old) => old.seconds != seconds;
}
