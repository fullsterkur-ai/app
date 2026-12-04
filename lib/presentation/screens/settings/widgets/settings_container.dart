import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/screens/settings/widgets/tappable_field.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:flutter/material.dart';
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
          return GestureDetector(
            onTap: () => context.push(value),
            child: Column(
              children: [
                TappableField(destination: value, name: key),
                if (index < optionLinks.entries.length - 1)
                  Divider(color: AppColor.fonts.secondary, thickness: 0.2),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
