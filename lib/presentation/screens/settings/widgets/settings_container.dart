import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

class SettingsContainer extends StatelessWidget {
  const SettingsContainer({super.key, required this.optionLinks});
  final Map<String, String> optionLinks;

  @override
  Widget build(BuildContext context) {
    return AppContainer(
      child: Column(
        spacing: 5,
        children: optionLinks.entries.indexed.map((e) {
          final (index, MapEntry(:key, :value)) = e;
          return Column(
            children: [
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => context.push(value),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(key),
                      Icon(
                        LucideIcons.chevron_right,
                        color: AppColor.fonts.primary,
                      ),
                    ],
                  ),
                ),
              ),
              if (index < optionLinks.entries.length - 1)
                Divider(color: AppColor.fonts.secondary, thickness: 0.2),
            ],
          );
        }).toList(),
      ),
    );
  }
}
