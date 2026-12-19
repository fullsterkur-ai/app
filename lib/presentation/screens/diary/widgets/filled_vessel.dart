import 'package:flutter/widgets.dart';

/// Draws one serving as a cup or a plate, filled to [fillFraction].
///
/// Used to show a nutrition target as a count of familiar servings ("2½ cups")
/// rather than a bare number of grams.
class FilledVesselPainter extends CustomPainter {
  const FilledVesselPainter({
    required this.fillFraction,
    required this.color,
    this.isPlate = false,
  });

  final double fillFraction;
  final Color color;
  final bool isPlate;

  @override
  void paint(Canvas canvas, Size size) {
    if (isPlate) {
      final center = Offset(size.width / 2, size.height / 2);
      final r = size.width * 0.44;
      canvas.drawCircle(
        center,
        r,
        Paint()..color = color.withValues(alpha: 0.16),
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r * 0.78),
        -1.57,
        6.283 * fillFraction.clamp(0.15, 1.0),
        true,
        Paint()..color = color,
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      return;
    }

    final cup = Path()
      ..moveTo(2, 2)
      ..lineTo(size.width - 2, 2)
      ..lineTo(size.width - 4.5, size.height - 2)
      ..lineTo(4.5, size.height - 2)
      ..close();
    canvas.drawPath(cup, Paint()..color = color.withValues(alpha: 0.15));
    canvas.save();
    canvas.clipPath(cup);
    final fillTop = size.height * (1.0 - fillFraction.clamp(0.15, 1.0));
    canvas.drawRect(
      Rect.fromLTRB(0, fillTop, size.width, size.height),
      Paint()..color = color,
    );
    canvas.restore();
    canvas.drawPath(
      cup,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(FilledVesselPainter old) =>
      old.fillFraction != fillFraction ||
      old.color != color ||
      old.isPlate != isPlate;
}
