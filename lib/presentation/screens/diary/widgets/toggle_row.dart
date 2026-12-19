import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/screens/diary/widgets/toggle.dart';
import 'package:flutter/widgets.dart';

/// A labelled on/off row for the diary's settings (phone reminders, research
/// participation, full-day nutrition).
///
/// Replaces `SwitchListTile`, which draws its text and thumb from the Material
/// theme. This app's root is a `WidgetsApp` with no Material theme, so those
/// rows fell back to the light palette and showed dark text on the dark
/// surface. Everything here comes from the app's own colour and font tokens.
class ToggleRow extends StatelessWidget {
  const ToggleRow({
    super.key,
    required this.title,
    required this.note,
    required this.value,
    this.onChanged,
    this.icon,
  });

  final String title;

  /// Supporting line under the title.
  final String note;
  final bool value;

  /// Pass null to show the row as disabled (e.g. while a save is in flight).
  final ValueChanged<bool>? onChanged;

  /// Optional leading glyph.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            size: 20,
            color: value ? AppColor.primary : AppColor.fonts.secondary,
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColor.fonts.primary,
                  fontSize: AppFont.normal,
                ),
              ),
              Text(
                note,
                style: TextStyle(
                  color: AppColor.fonts.secondary,
                  fontSize: AppFont.normal,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        AppToggle(value: value, onChanged: onChanged),
      ],
    );
  }
}
