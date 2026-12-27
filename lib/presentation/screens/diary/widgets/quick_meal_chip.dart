import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';

/// Shortcut to a common meal, shown in a row above the nutrition plan.
///
/// Takes [onTap] rather than a destination so the screen keeps its own
/// navigation.
class QuickMealChip extends StatelessWidget {
  const QuickMealChip({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: AppColor.secondary,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColor.primary.withValues(alpha: 0.2)),
          ),
          child: Row(
            spacing: 8,
            children: [
              Icon(icon, color: AppColor.primary, size: 18),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
