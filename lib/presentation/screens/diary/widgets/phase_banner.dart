import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

/// Header strip naming the nutrition phase the athlete is looking at
/// (Before / During / After a session).
class PhaseBanner extends StatelessWidget {
  const PhaseBanner({super.key, required this.phase});

  /// 0 = before, 1 = during, 2 = after.
  final int phase;

  static const _icons = [
    LucideIcons.flame,
    LucideIcons.droplets,
    LucideIcons.heart,
  ];
  static const _colors = [AppColor.warning, AppColor.primary, AppColor.success];
  static const _labels = [
    'Fuel up before training',
    'Stay fuelled mid-session',
    'Recover & rebuild',
  ];

  @override
  Widget build(BuildContext context) {
    final color = _colors[phase];
    return Container(
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.25), AppColor.secondary],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          Icon(_icons[phase], color: color, size: 22),
          Text(
            _labels[phase],
            style: TextStyle(fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}
