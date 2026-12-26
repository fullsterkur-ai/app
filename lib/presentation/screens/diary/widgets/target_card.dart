import 'package:app/presentation/screens/diary/common.dart';
import 'package:app/presentation/screens/diary/hydration.dart';
import 'package:app/presentation/screens/diary/widgets/portion_measure_strip.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

/// One nutrient target of the current phase: its range, what is left, and
/// shortcuts to log a drink or pick a food towards it.
class TargetCard extends StatelessWidget {
  const TargetCard({super.key, required this.target});

  final Map<String, dynamic> target;

  @override
  Widget build(BuildContext c) {
    final isFluid = target['nutrient'] == 'fluid';
    final completed = target['status'] == 'completed';
    // Nullable, like PortionMeasureStrip reads the same fields: a target that
    // arrives without its numbers should cost us the numbers, not the screen.
    final low = ((target['range_low'] as num?) ?? 0).toStringAsFixed(0);
    final high = ((target['range_high'] as num?) ?? 0).toStringAsFixed(0);
    final unit = target['unit']?.toString() ?? 'g';
    final remaining = ((target['remaining_amount'] as num?) ?? 0)
        .toStringAsFixed(0);
    final options = (target['suggested_options'] as List? ?? []).cast<String>();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              children: [
                Icon(
                  isFluid ? LucideIcons.droplets : LucideIcons.utensils,
                  size: 16,
                  color: completed ? AppColor.fonts.success : AppColor.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    target['label']?.toString() ?? 'Target',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Text(
                  '$low–$high $unit',
                  style: TextStyle(
                    color: completed
                        ? AppColor.fonts.success
                        : AppColor.fonts.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            hint(
              '${target['timing_window_label'] ?? ''}'
              '${completed ? ' · Completed' : ' · $remaining $unit remaining'}',
            ),
            if (!completed) PortionMeasureStrip(target: target),
            if (!completed && options.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final opt in options)
                    GestureDetector(
                      onTap: () {
                        if (isFluid) {
                          quickDrink(c);
                        } else {
                          c.push(
                            '/app/add-food',
                            extra: {
                              'nutrient': target['nutrient'],
                              'remaining': target['remaining_amount'],
                              'initialQuery': opt
                                  .split('(')
                                  .first
                                  .split('/')
                                  .first
                                  .trim(),
                            },
                          );
                        }
                      },
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColor.secondary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text(
                            opt,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColor.fonts.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            if (!completed)
              Button(
                text: isFluid ? 'Add a drink' : 'Choose food',
                variant: ButtonVariant.secondary,
                onTap: () {
                  if (isFluid) {
                    quickDrink(c);
                  } else {
                    c.push(
                      '/app/add-food',
                      extra: {
                        'nutrient': target['nutrient'],
                        'remaining': target['remaining_amount'],
                      },
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
