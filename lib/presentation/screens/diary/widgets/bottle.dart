import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/material.dart';

/// Water-bottle illustration used by the hydration screen. The size of the
/// drawing follows the bottle volume so 250 ml and 1 L read differently.
class Bottle extends StatelessWidget {
  const Bottle(this.ml, {super.key, this.small = false, this.glow = false});

  final int ml;
  final bool small;
  final bool glow;

  static double _heightFor(int ml) {
    if (ml <= 250) return 52;
    if (ml <= 500) return 64;
    if (ml <= 750) return 72;
    return 80;
  }

  @override
  Widget build(BuildContext context) {
    final height = _heightFor(ml) * (small ? 0.5 : 1.0);
    return Semantics(
      label: '$ml ml bottle',
      child: SizedBox(
        width: height * .46,
        height: height,
        child: CustomPaint(painter: _BottleArt(glow: glow)),
      ),
    );
  }
}

class _BottleArt extends CustomPainter {
  const _BottleArt({this.glow = false});

  final bool glow;

  static final _shell = Color.lerp(AppColor.primary, AppColor.background, .7)!;
  static final _waterLight = Color.lerp(AppColor.primary, Colors.white, .35)!;
  static final _waterDark = Color.lerp(AppColor.primary, Colors.black, .3)!;
  static final _rim = Color.lerp(AppColor.primary, Colors.white, .25)!;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.scale(s.width / 26, s.height / 60);
    final body = Path()
      ..moveTo(9, 7)
      ..lineTo(17, 7)
      ..quadraticBezierTo(17, 12, 21, 16)
      ..quadraticBezierTo(23, 20, 23, 25)
      ..lineTo(23, 55)
      ..quadraticBezierTo(23, 59, 19, 59)
      ..lineTo(7, 59)
      ..quadraticBezierTo(3, 59, 3, 55)
      ..lineTo(3, 25)
      ..quadraticBezierTo(3, 19, 6, 15)
      ..quadraticBezierTo(9, 11, 9, 7)
      ..close();

    if (glow) {
      canvas.drawPath(
        body,
        Paint()
          ..color = AppColor.primary.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
      );
    }
    canvas.drawPath(body, Paint()..color = _shell);
    canvas.save();
    canvas.clipPath(body);
    canvas.drawPath(
      Path()
        ..moveTo(0, 22)
        ..quadraticBezierTo(7, 18, 13, 22)
        ..quadraticBezierTo(19, 25, 26, 21)
        ..lineTo(26, 60)
        ..lineTo(0, 60)
        ..close(),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_waterLight, AppColor.primary, _waterDark],
        ).createShader(const Rect.fromLTWH(0, 0, 26, 60)),
    );
    canvas.drawLine(
      const Offset(7, 19),
      const Offset(7, 52),
      Paint()
        ..color = AppColor.fonts.primary.withValues(alpha: 0.25)
        ..strokeWidth = 1.6,
    );
    canvas.restore();
    canvas.drawPath(
      body,
      Paint()
        ..color = _rim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8, 2, 10, 6),
        const Radius.circular(1.8),
      ),
      Paint()..color = AppColor.primary,
    );
  }

  @override
  bool shouldRepaint(_BottleArt old) => old.glow != glow;
}
