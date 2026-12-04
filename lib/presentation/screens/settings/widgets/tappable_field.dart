import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

class TappableField extends StatelessWidget {
  const TappableField({
    super.key,
    required this.name,
    this.destination,
    this.action,
    this.value,
  });

  final String name;
  final String? value;
  final String? destination;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: action ?? () => context.push(destination ?? ''),
      child: Column(
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(name),
                Row(
                  spacing: 14,
                  children: [
                    if (value != null)
                      Text(
                        value.toString(),
                        style: TextStyle(color: AppColor.fonts.secondary),
                      ),
                    Icon(
                      LucideIcons.chevron_right,
                      color: AppColor.fonts.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
