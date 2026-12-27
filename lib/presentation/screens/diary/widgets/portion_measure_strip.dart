import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/screens/diary/widgets/filled_vessel.dart';
import 'package:flutter/widgets.dart';

/// Shows what is left of a [target] as familiar portions (cups of fluid,
/// cups of protein, plates of carbs) next to a short label.
class PortionMeasureStrip extends StatelessWidget {
  const PortionMeasureStrip({super.key, required this.target});

  final Map<String, dynamic> target;

  @override
  Widget build(BuildContext context) {
    final nutrient = target['nutrient']?.toString() ?? '';
    final rem = (target['remaining_amount'] as num?)?.toDouble() ?? 0;
    if (rem <= 0) return const SizedBox.shrink();

    final bool isFluid = nutrient == 'fluid';
    final bool isProtein = nutrient == 'protein';
    final Color fill = isFluid
        ? AppColor.primary
        : isProtein
        ? AppColor.success
        : AppColor.warning;

    final int vesselCount;
    final double lastFill;
    final String friendlyLabel;
    if (isFluid) {
      final cups = rem / 250.0;
      vesselCount = cups.ceil().clamp(1, 4);
      lastFill = (cups - (vesselCount - 1)).clamp(0.25, 1.0);
      friendlyLabel =
          '≈ ${cups.toStringAsFixed(cups % 1 == 0 ? 0 : 1)} ${cups <= 1.1 ? 'cup' : 'cups'} (250 ml each)';
    } else if (isProtein) {
      final servings = rem / 25.0;
      vesselCount = servings.ceil().clamp(1, 3);
      lastFill = (servings - (vesselCount - 1)).clamp(0.3, 1.0);
      friendlyLabel =
          '≈ ${servings.toStringAsFixed(servings % 1 == 0 ? 0 : 1)} ${servings <= 1.1 ? 'cup' : 'cups'} protein (or ${(rem / 6.5).round()} eggs)';
    } else {
      final plates = rem / 65.0;
      final cups = rem / 45.0;
      vesselCount = cups.ceil().clamp(1, 3);
      lastFill = (cups - (vesselCount - 1)).clamp(0.3, 1.0);
      friendlyLabel =
          '≈ ${plates.toStringAsFixed(1)} plate (${cups.toStringAsFixed(1)} cups cooked carbs)';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        spacing: 10,
        children: [
          Row(
            spacing: 4,
            children: [
              for (var i = 0; i < vesselCount; i++)
                SizedBox(
                  width: isFluid ? 18 : 22,
                  height: 22,
                  child: CustomPaint(
                    painter: FilledVesselPainter(
                      fillFraction: i == vesselCount - 1 ? lastFill : 1.0,
                      color: fill,
                      isPlate: !isFluid && !isProtein,
                    ),
                  ),
                ),
            ],
          ),
          Expanded(
            child: Text(
              friendlyLabel,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
