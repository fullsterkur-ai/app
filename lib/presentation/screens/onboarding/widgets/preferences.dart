import 'package:app/models/user_preferences.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/select.dart';
import 'package:app/utils/enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

class OnboardingPreferences extends StatefulWidget {
  const OnboardingPreferences({super.key, required this.pageController});

  final PageController pageController;

  @override
  State<StatefulWidget> createState() => _OnboardingPreferencesState();
}

class _OnboardingPreferencesState extends State<OnboardingPreferences> {
  String _weightPreference = 'Kilogram (kg)';
  String _distancePreference = 'Meters (m)';

  void nextPage() {
    widget.pageController.nextPage(
      duration: Durations.long1,
      curve: Curves.bounceIn,
    );
  }

  void skipStep() {
    nextPage();
  }

  void next() {
    final onboardingContext = context
        .read<ValueNotifier<Map<String, dynamic>>>();

    onboardingContext.value = {
      ...onboardingContext.value,
      'weightPreference': _weightPreference,
      'distancePreference': _distancePreference,
    };
    nextPage();
  }

  @override
  void initState() {
    super.initState();
    final onboardingContext = context
        .read<ValueNotifier<Map<String, dynamic>>>();

    _weightPreference =
        onboardingContext.value['weightPreference'] ?? _weightPreference;
    _distancePreference =
        onboardingContext.value['distancePreference'] ?? _distancePreference;
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                spacing: 14,
                children: [
                  const AppSelectField(
                    label: 'Preferred Language',
                    value: 'English',
                    options: ['English'],
                    onChanged: print,
                  ),
                  AppSelectField(
                    label: 'Weight Measurement',
                    value: _weightPreference,
                    options: WeightPreference.values.labels,
                    onChanged: (value) =>
                        setState(() => _weightPreference = value),
                  ),
                  AppSelectField(
                    label: 'Distance Measurement',
                    value: _distancePreference,
                    options: DistancePreference.values.labels,
                    onChanged: (value) =>
                        setState(() => _distancePreference = value),
                  ),
                ],
              ),
              Column(
                spacing: 8,
                children: [
                  Button(
                    text: 'Skip',
                    variant: ButtonVariant.secondary,
                    onTap: skipStep,
                  ),
                  Button(text: 'Next', onTap: next),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
