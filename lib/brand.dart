import 'package:material_ui/material_ui.dart';

/// The name users see. Android has its own copy in AndroidManifest.xml.
const appName = 'Resuleaf';

/// The app's logo: a page in the shape of a leaf. The same drawing is in
/// android/app/src/main/res/drawable, for the icon and the splash screen.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.size, this.color});

  /// The height. The logo is a little narrower.
  final double size;

  /// Null for the brand's gradient.
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(size * 40 / 48, size),
    painter: _LogoPainter(color),
  );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter(this.color);

  final Color? color;

  @override
  void paint(Canvas canvas, Size size) {
    const bounds = Rect.fromLTWH(0, 0, 40, 48);
    const round = Radius.circular(20), tip = Radius.circular(3);
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(
        RRect.fromRectAndCorners(
          bounds,
          topLeft: round,
          topRight: tip,
          bottomRight: round,
          bottomLeft: tip,
        ),
      );
    // The lines of text are holes.
    for (final (top, width) in const [
      (14.0, 20.0),
      (22.0, 20.0),
      (30.0, 12.0),
    ]) {
      path.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(10, top, width, 4),
          const Radius.circular(2),
        ),
      );
    }
    final paint = Paint();
    if (color case final color?) {
      paint.color = color;
    } else {
      paint.shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF657BFF), Color(0xFFA56BFF)],
      ).createShader(bounds);
    }
    canvas
      ..scale(size.width / bounds.width, size.height / bounds.height)
      ..drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.color != color;
}
