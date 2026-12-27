import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';

/// A small cartoon face for a night's sleep, from worn out ('Poor') to beaming
/// ('Great'), drawn in the app's colours.
class SleepFace extends StatelessWidget {
  const SleepFace({
    super.key,
    required this.quality,
    this.inverted = false,
    this.size = 44,
  });

  final String quality;

  /// White on blue, for a face on a selected tile.
  final bool inverted;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _FacePainter(
        quality,
        face: inverted ? AppColor.fonts.primary : AppColor.primary,
        ink: inverted ? AppColor.primary : AppColor.fonts.primary,
      ),
    ),
  );
}

/// Paints on a 48 x 48 canvas, scaled to the size it is given.
class _FacePainter extends CustomPainter {
  const _FacePainter(this.quality, {required this.face, required this.ink});

  final String quality;
  final Color face;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 48);
    final fill = Paint()..color = ink;
    final soft = Paint()..color = ink.withValues(alpha: .3);
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawCircle(const Offset(24, 24), 22, Paint()..color = face);

    // Both eyes, with [draw] called for the left one and its mirror image.
    void eyes(void Function() draw) {
      draw();
      canvas.save();
      canvas.translate(48, 0);
      canvas.scale(-1, 1);
      draw();
      canvas.restore();
    }

    void mouth(double y, double bend) => canvas.drawPath(
      Path()
        ..moveTo(16, y)
        ..quadraticBezierTo(24, y + bend, 32, y),
      line,
    );

    switch (quality) {
      case 'Poor':
        // Heavy lids, bags under the eyes and a frown.
        eyes(() {
          canvas.drawLine(const Offset(11, 21), const Offset(19, 18), line);
          canvas.drawArc(
            const Rect.fromLTWH(12, 18, 7, 7),
            0,
            3.14,
            true,
            fill,
          );
          canvas.drawOval(const Rect.fromLTWH(11, 27, 8, 3), soft);
        });
        mouth(37, -7);
      case 'Fair':
        // Half-open eyes and a flat mouth.
        eyes(() {
          canvas.drawLine(const Offset(11, 19), const Offset(20, 19), line);
          canvas.drawArc(
            const Rect.fromLTWH(12, 15, 7, 9),
            0,
            3.14,
            true,
            fill,
          );
        });
        mouth(33, 0);
      case 'Good':
        eyes(() {
          canvas.drawOval(const Rect.fromLTWH(13, 15, 5.5, 8), fill);
          canvas.drawCircle(const Offset(11, 28), 3, soft);
        });
        mouth(30, 9);
      default:
        // Eyes closed with joy over a wide open smile.
        eyes(() {
          canvas.drawPath(
            Path()
              ..moveTo(11, 21)
              ..quadraticBezierTo(15.5, 13, 20, 21),
            line,
          );
          canvas.drawCircle(const Offset(10, 27), 3, soft);
        });
        canvas.drawPath(
          Path()
            ..moveTo(15, 28)
            ..lineTo(33, 28)
            ..cubicTo(33, 42, 15, 42, 15, 28)
            ..close(),
          fill,
        );
    }
  }

  @override
  bool shouldRepaint(_FacePainter old) =>
      old.quality != quality || old.face != face || old.ink != ink;
}
