import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

/// The headline of the current phase's plan: what to focus on, when, and how
/// much is left. It is the first thing on the nutrition screen, so the
/// recommendation reads at a glance before the per-nutrient cards.
class PlanHero extends StatelessWidget {
  const PlanHero({
    super.key,
    required this.phaseLabel,
    required this.headline,
    this.timing,
    this.note,
    this.amounts,
    this.weightKg,
    this.onWeightTap,
  });

  /// "Before", "During" or "After" your workout.
  final String phaseLabel;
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
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColor.primary.withValues(alpha: 0.35),
            AppColor.secondary,
          ],
        ),
        border: Border.all(color: AppColor.primary.withValues(alpha: 0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              'YOUR PLAN · ${phaseLabel.toUpperCase()}',
              style: TextStyle(
                color: AppColor.fonts.info,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              headline,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            if (timing != null && timing!.isNotEmpty)
              Row(
                spacing: 6,
                children: [
                  Icon(
                    LucideIcons.clock,
                    size: 14,
                    color: AppColor.fonts.secondary,
                  ),
                  Expanded(
                    child: Text(
                      timing!,
                      style: TextStyle(color: AppColor.fonts.secondary),
                    ),
                  ),
                ],
              ),
            if (note != null && note!.isNotEmpty)
              Text(note!, style: TextStyle(color: AppColor.fonts.secondary)),
            if (amounts != null && amounts!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                amounts!,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColor.primary,
                  height: 1.15,
                ),
              ),
              Text(
                'still to have',
                style: TextStyle(color: AppColor.fonts.secondary, fontSize: 12),
              ),
            ],
            const SizedBox(height: 4),
            GestureDetector(
              onTap: onWeightTap,
              child: Row(
                spacing: 6,
                children: [
                  Icon(
                    LucideIcons.scale,
                    size: 14,
                    color: weightKg == null
                        ? AppColor.warning
                        : AppColor.fonts.secondary,
                  ),
                  Expanded(
                    child: Text(
                      weightKg == null
                          ? 'Add your weight so these amounts fit you'
                          : 'Made for ${weightKg!.toStringAsFixed(weightKg! % 1 == 0 ? 0 : 1)} kg',
                      style: TextStyle(
                        color: weightKg == null
                            ? AppColor.fonts.warning
                            : AppColor.fonts.secondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    weightKg == null ? 'Add' : 'Change',
                    style: TextStyle(
                      color: AppColor.fonts.info,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
