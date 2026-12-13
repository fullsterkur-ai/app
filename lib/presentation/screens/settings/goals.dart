import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/radio.dart';
import 'package:app/presentation/widgets/select.dart';
import 'package:app/services/user.service.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:toastification/toastification.dart';

class GoalsSettingsScreen extends StatefulWidget {
  const GoalsSettingsScreen({super.key});

  @override
  State<GoalsSettingsScreen> createState() => _GoalsSettingsScreenState();
}

class _GoalsSettingsScreenState extends State<GoalsSettingsScreen> {
  static const _experienceLevels = [
    'Novice (less than 1 year)',
    'Beginner (1 to 2 years)',
    'Intermediate (2 to 5 years)',
    'Advanced (5 to 10 years)',
    'Elite (10+ years)',
  ];
  String _experience = _experienceLevels[0];
  String _focus = 'health';

  void handleCancel() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  Future<void> handleUpdate() async {
    bool success = false;
    String? err;

    (success, err) = await updateMyGoals(
      _focus,
      _experienceLevels.indexOf(_experience),
    );

    if (!success) {
      return showNotification(
        context,
        title: err ?? 'An error occured',
        type: ToastificationType.error,
      );
    } else {
      return showNotification(context, title: 'Preferences updated!');
    }
  }

  Future<void> loadGoals() async {
    final goals = await fetchMyGoals();
    setState(() {
      _experience = goals['experienceLevel'] != null
          ? _experienceLevels[goals['experienceLevel']]
          : _experience;
      _focus = goals['focus'] ?? _focus;
    });
  }

  @override
  void initState() {
    super.initState();
    loadGoals();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsetsGeometry.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          AppSelectField(
            label: 'Experience',
            value: _experience,
            options: _experienceLevels,
            onChanged: (value) => setState(() => _experience = value),
          ),
          TertiaryHeading(text: 'Training focus'),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            alignment: WrapAlignment.start,
            children: [
              IntrinsicWidth(
                child: AppContainer(
                  child: Radio(
                    label: 'Strength',
                    value: 'strength',
                    groupValue: _focus,
                    onChanged: (value) => setState(() => _focus = value),
                  ),
                ),
              ),
              IntrinsicWidth(
                child: AppContainer(
                  child: Radio(
                    label: 'Hypertrophy',
                    value: 'hypertrophy',
                    groupValue: _focus,
                    onChanged: (value) => setState(() => _focus = value),
                  ),
                ),
              ),
              IntrinsicWidth(
                child: AppContainer(
                  child: Radio(
                    label: 'Endurance',
                    value: 'endurance',
                    groupValue: _focus,
                    onChanged: (value) => setState(() => _focus = value),
                  ),
                ),
              ),
              IntrinsicWidth(
                child: AppContainer(
                  child: Radio(
                    label: 'Health & Fitness',
                    value: 'health',
                    groupValue: _focus,
                    onChanged: (value) => setState(() => _focus = value),
                  ),
                ),
              ),
            ],
          ),
          Button(text: 'Update goals and experience', onTap: handleUpdate),
          Button(
            text: 'Cancel',
            variant: ButtonVariant.secondary,
            onTap: handleCancel,
          ),
        ],
      ),
    );
  }
}
