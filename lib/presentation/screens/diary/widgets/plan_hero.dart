import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

/// The headline of the current phase's plan: what to focus on, when, and how
/// much is left. It is the first thing on the nutrition screen, so the
/// recommendation reads at a glance before the per-nutrient cards.
class PlanHero extends StatelessWidget {
  const PlanHero({
    super.key,
    required this.headline,
    this.timing,
    this.note,
    this.amounts,
    this.weightKg,
    this.onWeightTap,
  });

  final String headline;
  final String? timing;

  /// A general tip, shown when there are no amounts to plan yet.
  final String? note;

  /// What is still to have, e.g. "50g carbs · 400ml fluid".
  final String? amounts;

  /// Null when the athlete has not added a body weight yet.
  final num? weightKg;
  final VoidCallback? onWeightTap;

  @override
  Widget build(BuildContext context) {
    final soft = TextStyle(
      color: AppColor.fonts.primary.withValues(alpha: 0.85),
      fontSize: AppFont.normal,
      height: 1.35,
    );
    final weight = weightKg;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColor.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            SecondaryHeading(text: headline),
            if (amounts != null && amounts!.isNotEmpty) ...[
              Text(
                amounts!,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              Text('Still to have', style: soft),
            ],
            if (timing != null && timing!.isNotEmpty)
              Row(
                spacing: 6,
                children: [
                  Icon(
                    LucideIcons.clock,
                    size: 16,
                    color: AppColor.fonts.primary,
                  ),
                  Expanded(child: Text(timing!, style: soft)),
                ],
              ),
            if (note != null && note!.isNotEmpty) Text(note!, style: soft),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onWeightTap,
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  spacing: 6,
                  children: [
                    Icon(
                      LucideIcons.scale,
                      size: 16,
                      color: AppColor.fonts.primary,
                    ),
                    Expanded(
                      child: Text(
                        weight == null
                            ? 'Add your weight to see how much to have'
                            : 'Made for ${weight.toStringAsFixed(weight % 1 == 0 ? 0 : 1)} kg',
                        style: soft,
                      ),
                    ),
                    Text(
                      weight == null ? 'Add' : 'Change',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
