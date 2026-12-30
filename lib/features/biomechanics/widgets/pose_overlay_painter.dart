import 'package:app/core/constants/theme/colors.dart';
import 'package:app/features/biomechanics/services/squat_kinematic_analyzer.dart';
import 'package:flutter/widgets.dart';

/// Renders real-time skeletal joints and bones over the squat camera preview,
/// color-coding knee alignment (Green if aligned, Amber/Red if valgus occurs).
class PoseOverlayPainter extends CustomPainter {
  final SmoothedSquatPose? pose;
  final double leftValgusDeg;
  final double rightValgusDeg;
  final bool mirrorHorizontally;

  const PoseOverlayPainter({
    required this.pose,
    required this.leftValgusDeg,
    required this.rightValgusDeg,
    this.mirrorHorizontally = false,
  });

  Offset _toCanvas(Point3D p, Size size) {
    final xNorm = mirrorHorizontally ? (1.0 - p.x) : p.x;
    return Offset(
      xNorm.clamp(0.0, 1.0) * size.width,
      p.y.clamp(0.0, 1.0) * size.height,
    );
  }

  Color _kneeColor(double valgusDeg) {
    if (valgusDeg >= 15.0) return AppColor.danger;
    if (valgusDeg >= 10.0) return AppColor.warning;
    return AppColor.success;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (pose == null) return;
    final p = pose!;

    final lShoulder = _toCanvas(p.leftShoulder, size);
    final rShoulder = _toCanvas(p.rightShoulder, size);
    final lHip = _toCanvas(p.leftHip, size);
    final rHip = _toCanvas(p.rightHip, size);
    final lKnee = _toCanvas(p.leftKnee, size);
    final rKnee = _toCanvas(p.rightKnee, size);
    final lAnkle = _toCanvas(p.leftAnkle, size);
    final rAnkle = _toCanvas(p.rightAnkle, size);

    final torsoPaint = Paint()
      ..color = AppColor.primary
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final leftLegPaint = Paint()
      ..color = _kneeColor(leftValgusDeg)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final rightLegPaint = Paint()
      ..color = _kneeColor(rightValgusDeg)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    // Torso & Pelvis
    canvas.drawLine(lShoulder, rShoulder, torsoPaint);
    canvas.drawLine(lShoulder, lHip, torsoPaint);
    canvas.drawLine(rShoulder, rHip, torsoPaint);
    canvas.drawLine(lHip, rHip, torsoPaint);

    // Left Leg (Hip -> Knee -> Ankle)
    canvas.drawLine(lHip, lKnee, leftLegPaint);
    canvas.drawLine(lKnee, lAnkle, leftLegPaint);

    // Right Leg (Hip -> Knee -> Ankle)
    canvas.drawLine(rHip, rKnee, rightLegPaint);
    canvas.drawLine(rKnee, rAnkle, rightLegPaint);

    // Draw joints
    final neutralJointPaint = Paint()
      ..color = AppColor.fonts.primary
      ..style = PaintingStyle.fill;

    for (final pt in <Offset>[
      lShoulder,
      rShoulder,
      lHip,
      rHip,
      lAnkle,
      rAnkle,
    ]) {
      canvas.drawCircle(pt, 5.0, neutralJointPaint);
    }

    // Highlight knees with alignment color + ring
    _drawHighlightedJoint(canvas, lKnee, _kneeColor(leftValgusDeg));
    _drawHighlightedJoint(canvas, rKnee, _kneeColor(rightValgusDeg));
  }

  void _drawHighlightedJoint(Canvas canvas, Offset center, Color color) {
    final haloPaint = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 11.0, haloPaint);

    final corePaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 6.5, corePaint);
  }

  @override
  bool shouldRepaint(covariant PoseOverlayPainter oldDelegate) {
    return oldDelegate.pose != pose ||
        oldDelegate.leftValgusDeg != leftValgusDeg ||
        oldDelegate.rightValgusDeg != rightValgusDeg;
  }
}
