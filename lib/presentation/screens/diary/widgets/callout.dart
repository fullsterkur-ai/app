import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/material.dart';

enum CalloutTone { info, success, warning }

/// Tinted advice box used across the diary (hydration banner, intra-workout
/// warnings, quick-bite feedback). Colours come from the theme tokens so every
/// callout keeps the same contrast against the dark background.
class Callout extends StatelessWidget {
  const Callout({
    super.key,
    required this.icon,
    required this.body,
    this.tone = CalloutTone.info,
    this.title,
    this.child,
  });

  final IconData icon;
  final String body;
  final CalloutTone tone;
  final String? title;

  /// Optional actions rendered under the message.
  final Widget? child;

  Color get _accent => switch (tone) {
    CalloutTone.info => AppColor.info,
    CalloutTone.success => AppColor.success,
    CalloutTone.warning => AppColor.warning,
  };

  Color get _accentFont => switch (tone) {
    CalloutTone.info => AppColor.fonts.info,
    CalloutTone.success => AppColor.fonts.success,
    CalloutTone.warning => AppColor.fonts.warning,
  };

  @override
  Widget build(BuildContext context) {
    final header = Row(
      spacing: 8,
      children: [
        Icon(icon, color: _accentFont, size: 18),
        if (title == null)
          Expanded(child: Text(body))
        else
          Text(
            title!,
            style: TextStyle(color: _accentFont, fontWeight: FontWeight.w700),
          ),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Color.lerp(_accent, AppColor.background, .82),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          header,
          if (title != null) Text(body, style: const TextStyle(height: 1.35)),
          ?child,
        ],
      ),
    );
  }
}
