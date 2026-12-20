import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/shells/app/widgets/settings_icon.dart';
import 'package:app/presentation/shells/app/widgets/tab.dart';
import 'package:app/presentation/widgets/branding.dart';
import 'package:flutter/widgets.dart';

class Webnavbar extends StatelessWidget {
  const Webnavbar({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: AppColor.secondary),
      child: Padding(
        padding: const EdgeInsetsGeometry.all(14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              spacing: 10,
              children: [
                AppIcon(height: AppFont.header.primary * 2),
                AppLogo(size: AppFont.header.primary),
              ],
            ),
            const Row(
              spacing: 20,
              children: [
                AppShellTab(title: 'Home', route: '/app'),
                AppShellTab(title: 'Train', route: '/app/train'),
                AppShellTab(title: 'Recovery', route: '/app/recovery'),
                AppShellTab(title: 'Profile', route: '/app/profile'),
                SettingsIcon(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
