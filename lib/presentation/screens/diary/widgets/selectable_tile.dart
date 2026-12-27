import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/material.dart';

/// A tappable label used for the diary's single-choice rows (bottle sizes,
/// drink types, portion sizes). Keeps selection styling in one place instead of
/// restyling a [Container] at every call site.
class SelectableTile extends StatelessWidget {
  const SelectableTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    this.background = AppColor.background,
    this.pill = false,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final EdgeInsets padding;

  /// Optional leading glyph, used by the food shortcuts in the food picker.
  final IconData? icon;

  /// Colour shown when the tile is not selected — pass the colour of the
  /// surface the tile sits on top of so the two stay distinguishable.
  final Color background;
  final bool pill;

  Text _label() => Text(
    label,
    style: TextStyle(
      fontWeight: FontWeight.w600,
      color: selected ? AppColor.fonts.primary : AppColor.fonts.secondary,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: padding,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColor.primary : background,
          borderRadius: BorderRadius.circular(pill ? 20 : 12),
        ),
        child: icon == null
            ? FittedBox(fit: BoxFit.scaleDown, child: _label())
            : Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? AppColor.fonts.primary : AppColor.primary,
                  ),
                  Flexible(
                    child: FittedBox(fit: BoxFit.scaleDown, child: _label()),
                  ),
                ],
              ),
      ),
    );
  }
}
