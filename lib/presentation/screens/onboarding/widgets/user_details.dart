import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/date_input.dart';
import 'package:app/presentation/widgets/inputs/numeric_input.dart';
import 'package:app/presentation/widgets/radio.dart';
import 'package:app/presentation/widgets/select.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Durations;
import 'package:provider/provider.dart';

class OnboardingUserDetails extends StatefulWidget {
  OnboardingUserDetails({super.key, required this.pageController});

  final PageController pageController;

  @override
  State<StatefulWidget> createState() => _OnboardingUserDetailsState();
}

class _OnboardingUserDetailsState extends State<OnboardingUserDetails> {
  static const _experienceLevels = [
    'Novice (less than 1 year)',
    'Beginner (1 to 2 years)',
    'Intermediate (2 to 5 years)',
    'Advanced (5 to 10 years)',
    'Elite (10+ years)',
  ];

  final _birthdateController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();

  String _gender = 'Male';
  String _experience = _experienceLevels[0];
  String _focus = 'health';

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
      'weight': double.tryParse(_weightController.text),
      'height': double.tryParse(_heightController.text),
      'birthdate': _birthdateController.text,
      'gender': _gender,
      'experience': _experience,
      'focus': _focus,
    };
    nextPage();
  }

  @override
  void initState() {
    super.initState();
    final onboardingContext = context
        .read<ValueNotifier<Map<String, dynamic>>>();

    final onboardingValues = onboardingContext.value;

    _weightController.text = onboardingValues['weight'].toString();
    _heightController.text = onboardingValues['height'].toString();
    _birthdateController.text = onboardingValues['birthdate'] ?? '';
    _gender = onboardingValues['gender'] ?? _gender;
    _experience = onboardingValues['experience'] ?? _experience;
    _focus = onboardingValues['focus'] ?? _focus;
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                spacing: 14,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSelectField(
                    label: 'Gender',
                    value: _gender,
                    options: const ['Male', 'Female', 'Other'],
                    onChanged: (value) => setState(() => _gender = value),
                  ),
                  NumericInput(
                    inputProperties: InputProperties(
                      label: 'Your Weight',
                      controller: _weightController,
                    ),
                    suffix: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColor.secondary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Padding(
                        padding: EdgeInsetsGeometry.symmetric(
                          vertical: 5,
                          horizontal: 10,
                        ),
                        child: Text('kg'),
                      ),
                    ),
                  ),
                  NumericInput(
                    inputProperties: InputProperties(
                      label: 'Your Height',
                      controller: _heightController,
                    ),
                    suffix: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColor.secondary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Padding(
                        padding: EdgeInsetsGeometry.symmetric(
                          vertical: 5,
                          horizontal: 10,
                        ),
                        child: Text('cm'),
                      ),
                    ),
                  ),
                  DateInput(
                    inputProperties: InputProperties(
                      label: 'Birthdate',
                      controller: _birthdateController,
                    ),
                    mode: CupertinoDatePickerMode.date,
                  ),
                  AppSelectField(
                    label: 'Experience',
                    value: _experience,
                    options: _experienceLevels,
                    onChanged: (value) => setState(() => _experience = value),
                  ),
                  Text(
                    'Training Focus',
                    style: TextStyle(color: AppColor.fonts.secondary),
                  ),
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
                            onChanged: (value) =>
                                setState(() => _focus = value),
                          ),
                        ),
                      ),
                      IntrinsicWidth(
                        child: AppContainer(
                          child: Radio(
                            label: 'Hypertrophy',
                            value: 'hypertrophy',
                            groupValue: _focus,
                            onChanged: (value) =>
                                setState(() => _focus = value),
                          ),
                        ),
                      ),
                      IntrinsicWidth(
                        child: AppContainer(
                          child: Radio(
                            label: 'Endurance',
                            value: 'endurance',
                            groupValue: _focus,
                            onChanged: (value) =>
                                setState(() => _focus = value),
                          ),
                        ),
                      ),
                      IntrinsicWidth(
                        child: AppContainer(
                          child: Radio(
                            label: 'Health & Fitness',
                            value: 'health',
                            groupValue: _focus,
                            onChanged: (value) =>
                                setState(() => _focus = value),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Column(
                spacing: 8,
                children: [
                  const SizedBox(height: 20),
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
