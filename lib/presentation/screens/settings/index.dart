import 'package:app/core/constants/theme/colors.dart';
import 'package:app/models/user.dart';
import 'package:app/presentation/screens/settings/widgets/settings_container.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/profilePicture.dart';
import 'package:app/services/auth.service.dart';
import 'package:app/services/user.service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<StatefulWidget> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final Future<User> user = fetchMe();

  void handleLogout() {
    logout();
    context.go('/loading');
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsetsGeometry.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          AppContainer(
            child: FutureBuilder(
              future: user,
              builder: (context, snapshot) {
                if (snapshot.data != null) {
                  final user = snapshot.data!;
                  return GestureDetector(
                    onTap: () => context.push('/settings/account'),
                    child: Column(
                      children: [
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                spacing: 20,
                                children: [
                                  ProfilePicture(user, size: 40),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: 4,
                                    children: [
                                      Text(
                                        user.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(user.email),
                                      Text(
                                        'Member since ${user.createdAt?.toLocal().toString().split(' ').first ?? ''}',
                                        style: TextStyle(
                                          color: AppColor.fonts.secondary,
                                          fontWeight: FontWeight.w100,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Icon(
                                LucideIcons.chevron_right,
                                color: AppColor.fonts.primary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return const Text('Loading...');
              },
            ),
          ),
          TertiaryHeading(text: 'Training'),
          const SettingsContainer(
            optionLinks: {'Goals and Experience': '/settings/goals'},
          ),
          TertiaryHeading(text: 'Preferences'),
          const SettingsContainer(
            optionLinks: {
              'Language': '/settings/language',
              'Measurement Units': '/settings/measurements',
              'Smallest Weight Plate': '/settings/plates',
            },
          ),
          TertiaryHeading(text: 'Environment & Nutrition'),
          const SettingsContainer(
            optionLinks: {
              'Training Environment': '/app/training-environment',
              'Training Location': '/app/training-location',
              'Food Preferences': '/app/food-preferences',
              'Nutrition Preferences': '/app/nutrition-preferences',
              'Notifications & Reminders': '/app/reminder-settings',
            },
          ),
          TertiaryHeading(text: 'History'),
          const SettingsContainer(
            optionLinks: {
              'Sleep History': '/app/sleep-history',
              'Hydration History': '/app/hydration',
              'Food History': '/app/food-history',
            },
          ),
          // developer note: commented down the following lines as implementing privacy rules (visibility and data usage)
          // is not possible at this stage. The reasons being complexity and the app itself not having enough features
          // to support such settings.
          // todo: Implement these features later.
          /*TertiaryHeading(text: 'Privacy'),
          const SettingsContainer(
            optionLinks: {'Visibility': '', 'Data Usage': ''},
          ),*/
          TertiaryHeading(text: 'Help'),
          const SettingsContainer(
            optionLinks: {
              'FAQ (Frequently Asked Questions)': '/settings/faq',
              'Terms and Conditions': '/settings/terms',
              'Privacy Policy': '/settings/privacy-policy',
            },
          ),
          Button(
            text: 'Logout',
            variant: ButtonVariant.danger_secondary,
            onTap: handleLogout,
          ),
        ],
      ),
    );
  }
}
