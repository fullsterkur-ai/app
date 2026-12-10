import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/clickable.dart';
import 'package:flutter/widgets.dart';

class MediaPill extends StatelessWidget {
  const MediaPill({
    super.key,
    required this.text,
    this.active = false,
    this.onTap,
  });

  final String text;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Clickable(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColor.secondary, width: 1),
          color: active ? AppColor.secondary : AppColor.background,
        ),
        child: Padding(
          padding: const EdgeInsetsGeometry.symmetric(
            horizontal: 14,
            vertical: 8,
          ),
          child: Text(text),
        ),
      ),
    );
  }
}
