import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

/// A short note for plan feedback, marked with an icon. [severity] is `danger`, `warning`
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
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Icon(LucideIcons.info, size: 18, color: accent),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    titleText,
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    bodyText,
                    style: TextStyle(
                      color: AppColor.fonts.primary,
                      height: 1.35,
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
