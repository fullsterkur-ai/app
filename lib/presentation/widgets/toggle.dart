import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';

/// On/off control, for anywhere a Material [Switch] would otherwise be used.
///
/// The app root is a `WidgetsApp`, not a `MaterialApp`, so there is no
/// Material ancestor or Material theme available by default. A `Switch`
/// without one either throws or falls back to the light theme. This is built
/// from plain widgets so it keeps the app's own colours wherever it is used.
class AppToggle extends StatelessWidget {
  const AppToggle({super.key, required this.value, this.onChanged});

  final bool value;

  /// Pass null to show the control as disabled.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? () => onChanged!(!value) : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 46,
          height: 28,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value ? AppColor.primary : AppColor.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: value ? AppColor.primary : AppColor.fonts.secondary,
            ),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 150),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: value
                    ? AppColor.fonts.primary
                    : AppColor.fonts.secondary,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
