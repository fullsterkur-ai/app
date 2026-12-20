import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/shells/app/widgets/settings_icon.dart';
import 'package:flutter/widgets.dart';

class Header extends StatelessWidget {
  const Header({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(color: AppColor.primary),
      child: Padding(
        padding: EdgeInsetsGeometry.all(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [SettingsIcon()],
        ),
      ),
    );
  }
}
