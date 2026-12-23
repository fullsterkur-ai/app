import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';

const _accent = AppColor.primary;
const _faded = Color(0x5522D3EE);
const _white = Color(0xFFFFFFFF);

class AnalyzingLoader extends StatefulWidget {
  const AnalyzingLoader({super.key});

  @override
  State<AnalyzingLoader> createState() => _AnalyzingLoaderState();
}

class _AnalyzingLoaderState extends State<AnalyzingLoader>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              size: const Size(220, 220),
              painter: _SquatPainter(_controller.value),
            ),
          ),
        ],
      ),
    );
  }
}

class _SquatPainter extends CustomPainter {
  const _SquatPainter(this.progress);

  final double progress;

  // when the magnifier is on screen, as fractions of the loop
  static const _lensStart = 0.55;
  static const _lensEnd = 0.95;

  @override
  void paint(Canvas canvas, Size size) {
    final rep = (progress * 3) % 1;
    final depth = Curves.easeInOut.transform(1 - (rep * 2 - 1).abs());
    Offset move(Offset top, Offset bottom) => Offset.lerp(top, bottom, depth)!;

    const ankle = Offset(110, 195);
    final knee = move(const Offset(112, 150), const Offset(140, 160));
    final hip = move(const Offset(108, 105), const Offset(92, 158));
    final shoulder = move(const Offset(112, 58), const Offset(114, 116));
    final joints = [shoulder, hip, knee, ankle];

    void drawFigure() {
      final body = _line(_accent, 5);
      canvas.drawLine(
        const Offset(40, 200),
        const Offset(180, 200),
        _line(_faded, 2),
      );
      canvas.drawLine(ankle, const Offset(135, 197), body);
      canvas.drawCircle(shoulder, 24, _line(_faded, 2));
      canvas.drawLine(ankle, knee, body);
      canvas.drawLine(knee, hip, body);
      canvas.drawLine(hip, shoulder, body);
      canvas.drawCircle(
        shoulder + const Offset(10, -22),
        10,
        Paint()..color = _accent,
      );

      for (final joint in joints) {
        canvas.drawCircle(joint, 5, Paint()..color = _white);
        canvas.drawCircle(joint, 10, _line(_faded, 2));
      }
    }

    final local = (progress - _lensStart) / (_lensEnd - _lensStart);
    if (local <= 0 || local >= 1) {
      drawFigure();
      return;
    }

    // grows in at the start, shrinks out at the end
    final edge = local < 0.5 ? local : 1 - local;
    final show = Curves.easeOut.transform((edge / 0.15).clamp(0.0, 1.0));

    final travel = Curves.easeInOut.transform(local) * (joints.length - 1);
    final i = travel.floor().clamp(0, joints.length - 2);
    final lens = Offset.lerp(joints[i], joints[i + 1], travel - i)!;
    final radius = 20 * show;
    final lensRect = Rect.fromCircle(center: lens, radius: radius);

    // normal figure outside the lens
    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect((Offset.zero & size).inflate(50))
        ..addOval(lensRect),
    );
    drawFigure();
    canvas.restore();

    // zoomed figure inside the lens
    canvas.save();
    canvas.clipPath(Path()..addOval(lensRect));
    canvas.translate(lens.dx, lens.dy);
    canvas.scale(1.5);
    canvas.translate(-lens.dx, -lens.dy);
    drawFigure();
    canvas.restore();

    // rim and handle
    canvas.drawCircle(lens, radius, _line(_white, 3 * show));
    canvas.drawLine(
      lens + const Offset(14, 14) * show,
      lens + const Offset(27, 27) * show,
      _line(_white, 5 * show),
    );
  }

  Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  @override
  bool shouldRepaint(_SquatPainter old) => old.progress != progress;
}
