import 'dart:math';

import 'package:app/presentation/screens/diary/common.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/clickable.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';

const _goalHours = 8;

class SleepCard extends StatelessWidget {
  const SleepCard({super.key, required this.diary, required this.onTap});

  final AthleteDiary diary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final nights = [...diary.entries('sleep')]
      ..sort((a, b) => entryTime(b).compareTo(entryTime(a)));
    final night = nights
        .where((n) => now.difference(entryTime(n)).inHours < 24)
        .firstOrNull;
    final hours = night == null
        ? 0.0
        : max(
            0,
            entryTime(night)
                    .difference(DateTime.parse(night['start'] as String))
                    .inMinutes /
                60,
          ).toDouble();
    final sleeping =
        diary.data['bedtime'] != null && diary.data['wake'] == null;

    return Clickable(
      onTap: onTap,
      child: AppContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 12,
          children: [
            TertiaryHeading(text: 'Sleep'),
            Center(
              child: SizedBox.square(
                dimension: 116,
                child: CustomPaint(
                  painter: _RingPainter(min(hours / _goalHours, 1)),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${hours.toStringAsFixed(1).replaceFirst('.0', '')} hours',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        hint('of $_goalHours hours'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Text(
              sleeping
                  ? 'Sleeping now'
                  : night == null
                  ? 'Not logged yet'
                  : '${night['quality']} quality',
              textAlign: TextAlign.center,
            ),
            Button(
              text: sleeping ? "I'm awake" : 'Sleep now',
              variant: ButtonVariant.secondary,
              onTap: onTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 12.0;
    final ring = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas.drawArc(ring, 0, 2 * pi, false, paint..color = AppColor.background);
    canvas.drawArc(
      ring,
      -pi / 2,
      2 * pi * progress,
      false,
      paint..color = AppColor.primary,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
