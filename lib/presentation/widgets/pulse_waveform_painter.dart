import 'dart:math' as math;

import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';

/// CustomPainter that renders a smooth, real-time photoplethysmogram (PPG)
/// pulse waveform styled to match the Fullsterkur dark-mode UI palette.
class PulseWaveformPainter extends CustomPainter {
  final List<double> values;
  final Color primaryColor;
  final bool isMeasuring;
  final double animationPhase;

  PulseWaveformPainter({
    required this.values,
    required this.primaryColor,
    this.isMeasuring = false,
    this.animationPhase = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawGrid(canvas, size);

    if (values.length < 2) {
      _drawIdleGuideline(canvas, size);
      return;
    }

    double minVal = values.first;
    double maxVal = values.first;
    for (final v in values) {
      if (v < minVal) minVal = v;
      if (v > maxVal) maxVal = v;
    }

    double range = maxVal - minVal;
    if (range < 0.001) {
      range = 1.0;
    }

    const double verticalPadding = 18.0;
    final double usableHeight = size.height - (verticalPadding * 2);

    final List<Offset> points = <Offset>[];
    final double stepX = size.width / (values.length - 1);

    for (int i = 0; i < values.length; i++) {
      final double normalized = (values[i] - minVal) / range;
      final double y =
          size.height - verticalPadding - (normalized * usableHeight);
      final double x = i * stepX;
      points.add(Offset(x, y));
    }

    final Path wavePath = Path();
    wavePath.moveTo(points.first.dx, points.first.dy);

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final controlPointX = p0.dx + (p1.dx - p0.dx) / 2.0;
      wavePath.cubicTo(
        controlPointX,
        p0.dy,
        controlPointX,
        p1.dy,
        p1.dx,
        p1.dy,
      );
    }

    // 1. Gradient fill under the pulse wave
    final Path fillPath = Path.from(wavePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final fillGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[
        primaryColor.withValues(alpha: 0.30),
        primaryColor.withValues(alpha: 0.06),
        const Color(0x00000000),
      ],
      stops: const <double>[0.0, 0.65, 1.0],
    );

    final fillPaint = Paint()
      ..shader = fillGradient.createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      )
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    // 2. Outer glow pass
    final glowPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.30)
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);

    canvas.drawPath(wavePath, glowPaint);

    // 3. Sharp primary trace
    final strokePaint = Paint()
      ..color = primaryColor
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    canvas.drawPath(wavePath, strokePaint);

    // 4. Leading pulse dot during active measurement
    if (isMeasuring && points.isNotEmpty) {
      final leadingPoint = points.last;
      final pulseRadius = 4.5 + 1.8 * math.sin(animationPhase * 2 * math.pi);

      final haloPaint = Paint()
        ..color = primaryColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(leadingPoint, pulseRadius + 4, haloPaint);

      final dotPaint = Paint()
        ..color = AppColor.fonts.primary
        ..style = PaintingStyle.fill;
      canvas.drawCircle(leadingPoint, pulseRadius, dotPaint);
    }
  }

  void _drawGrid(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColor.fonts.secondary.withValues(alpha: 0.14)
      ..strokeWidth = 1.0;

    const int horizontalDivisions = 4;
    for (int i = 1; i < horizontalDivisions; i++) {
      final y = size.height * (i / horizontalDivisions);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    const int verticalDivisions = 6;
    for (int i = 1; i < verticalDivisions; i++) {
      final x = size.width * (i / verticalDivisions);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
  }

  void _drawIdleGuideline(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final idlePaint = Paint()
      ..color = AppColor.fonts.secondary.withValues(alpha: 0.35)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const double dashWidth = 6.0;
    const double dashSpace = 4.0;
    double startX = 0.0;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, midY),
        Offset(math.min(startX + dashWidth, size.width), midY),
        idlePaint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant PulseWaveformPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.isMeasuring != isMeasuring ||
        oldDelegate.animationPhase != animationPhase;
  }
}
