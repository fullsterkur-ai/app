import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';

/// A left-accented note for plan feedback. [severity] is `danger`, `warning`
/// or anything else for an informational note.
class FeedbackCard extends StatelessWidget {
  const FeedbackCard({
    super.key,
    required this.titleText,
    required this.bodyText,
    required this.severity,
  });

  final String titleText;
  final String bodyText;
  final String severity;

  @override
  Widget build(BuildContext context) {
    final accent = switch (severity) {
      'danger' => AppColor.danger,
      'warning' => AppColor.warning,
      _ => AppColor.primary,
    };
    final titleColor = switch (severity) {
      'danger' => AppColor.fonts.danger,
      'warning' => AppColor.fonts.warning,
      _ => AppColor.fonts.info,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: accent, width: 4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              titleText,
              style: TextStyle(color: titleColor, fontWeight: FontWeight.bold),
            ),
            Text(
              bodyText,
              style: TextStyle(color: AppColor.fonts.primary, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}
