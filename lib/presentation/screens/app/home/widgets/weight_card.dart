import 'package:app/presentation/screens/diary/common.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/date_chart.dart';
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
    final history = <DatedValue>[
      for (final e in diary.entries('weightHistory'))
        (time: entryTime(e), value: (e['kg'] as num).toDouble()),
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
          if (history.isNotEmpty) DateChart(values: history, unit: 'kg'),
        ],
      ),
    );
  }
}
