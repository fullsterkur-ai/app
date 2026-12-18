import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/material.dart';

/// Round increment/decrement control for the hydration bottle counter.
class StepCircle extends StatelessWidget {
  const StepCircle({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColor.background,
            shape: BoxShape.circle,
            border: Border.all(
              color: enabled
                  ? AppColor.fonts.secondary.withValues(alpha: 0.35)
                  : Colors.transparent,
            ),
          ),
          child: Icon(
            icon,
            size: 18,
            color: enabled
                ? AppColor.fonts.primary
                : AppColor.fonts.secondary.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}
