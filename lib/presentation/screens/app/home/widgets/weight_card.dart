import 'dart:math';

import 'package:app/presentation/screens/diary/common.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';

/// The latest body weight and how it changed. Saving a new weight also asks for
/// a new nutrition plan, because the amounts depend on it.
class WeightCard extends StatelessWidget {
  const WeightCard({super.key, required this.diary, required this.onLog});

  final AthleteDiary diary;
  final VoidCallback? onLog;

  @override
  Widget build(BuildContext context) {
    final weight = diary.data['bodyWeightKg'] as num?;
    final updated = DateTime.tryParse(diary.data['bodyWeightUpdatedAt'] ?? '');
    final history = [
      for (final e in (diary.data['weightHistory'] as List? ?? []))
        ((e as Map)['kg'] as num).toDouble(),
    ];

    return AppContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TertiaryHeading(text: 'Weight'),
              Button(
                text: 'Log weight',
                width: 140,
                variant: ButtonVariant.secondary,
                disabled: onLog == null,
                onTap: onLog,
              ),
            ],
          ),
          if (weight == null)
            hint('Add your weight to get your own food and water amounts.')
          else
            Text(
              [
                '${weight.toStringAsFixed(weight % 1 == 0 ? 0 : 1)} kg',
                if (updated != null) stamp(context, updated),
              ].join(', '),
            ),
          if (history.length > 1) WeightChart(history),
        ],
      ),
    );
  }
}

class WeightChart extends StatelessWidget {
  const WeightChart(this.weights, {super.key});

  final List<double> weights;

  @override
  Widget build(BuildContext context) {
    final low = weights.reduce(min).floor();
    var high = max(weights.reduce(max).ceil(), low + 2);
    if ((high - low).isOdd) high++;

    return Semantics(
      label: 'Weight from ${weights.first} to ${weights.last} kg',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColor.background,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final kg in [high, (high + low) ~/ 2, low])
                      SizedBox(height: 20, child: hint('$kg')),
                  ],
                ),
                Expanded(
                  child: CustomPaint(
                    painter: _LinePainter(
                      weights,
                      low.toDouble(),
                      high.toDouble(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.weights, this.low, this.high);

  final List<double> weights;
  final double low;
  final double high;

  @override
  void paint(Canvas canvas, Size size) {
    // Half of a label's height, so the lines meet the middle of the numbers.
    const inset = 10.0;
    final height = size.height - inset * 2;
    final grid = Paint()..color = AppColor.fonts.secondary;
    for (final part in [0.0, 0.5, 1.0]) {
      final y = inset + height * part;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final step = (size.width - 8) / (weights.length - 1);
    final points = [
      for (final (i, kg) in weights.indexed)
        Offset(4 + i * step, inset + height * (high - kg) / (high - low)),
    ];
    canvas.drawPath(
      Path()..addPolygon(points, false),
      Paint()
        ..color = AppColor.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (final point in points) {
      canvas.drawCircle(point, 3, Paint()..color = AppColor.primary);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.weights != weights || old.low != low || old.high != high;
}
