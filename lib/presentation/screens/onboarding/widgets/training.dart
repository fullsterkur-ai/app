import 'package:app/core/constants/theme/colors.dart';
import 'package:app/models/user.dart';
import 'package:app/models/user_preferences.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/plate_picker/index.dart';
import 'package:app/services/user.service.dart';
import 'package:app/utils/enums.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';

class OnboardingTraining extends StatefulWidget {
  const OnboardingTraining({super.key, required this.pageController});

  final PageController pageController;

  @override
  State<StatefulWidget> createState() => _OnboardingTrainingState();
}

class _OnboardingTrainingState extends State<OnboardingTraining> {
  double _selectedWeight = 0.5;
  final _initialWeight = 0.5;

  Map<String, dynamic> _normalizePayload(Map<String, dynamic> values) {
    bool hasValue(dynamic v) =>
        v != null && v != '' && v != 0 && (v is! List || v.isNotEmpty);

    final preferences = UserPreferences(
      measurements: MeasurementPreferences(
        weight: values['weightPreference'] != null
            ? WeightPreference.values.fromLabel(values['weightPreference'])
            : WeightPreference.kg,
        distance: values['distancePreference'] != null
            ? DistancePreference.values.fromLabel(values['distancePreference'])
            : DistancePreference.m,
      ),
      minimumWeightIncrement: values['smallestIncrement'],
    );

    return {
      'preferences': preferences.toJson(),
      if (hasValue(values['weight'])) 'weight': values['weight'],
      if (hasValue(values['height'])) 'height': values['height'],
      if (hasValue(values['birthdate']))
        'birthdate': () {
          final parts = values['birthdate'].split('/');
          return '${parts[2]}-${parts[1]}-${parts[0]}';
        }(),
      'gender': (values['gender'] ?? UserGender.other.name)
          .toString()
          .toLowerCase(),
      if (hasValue(values['focus'])) 'focus': values['focus'],
      if (hasValue(values['experience']))
        'experienceLevel': UserExperienceLevel.values
            .fromLabel(values['experience'])
            .index,
    };
  }

  Future<void> handleSubmit() async {
    final onboardingContext = context
        .read<ValueNotifier<Map<String, dynamic>>>();

    final updatedContext = onboardingContext.value = {
      ...onboardingContext.value,
      'smallestIncrement':
          (_selectedWeight == 0 ? _initialWeight : _selectedWeight) / 2,
    };

    bool success;
    String? error;
    (success, error) = await completeOnboarding(
      _normalizePayload(updatedContext),
    );

    if (success) return context.go('/app');
    showNotification(
      context,
      title: error ?? 'An error occured, please try again later',
      type: ToastificationType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  spacing: 14,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Smallest Weight Plate',
                      style: TextStyle(color: AppColor.fonts.secondary),
                    ),
                    PlatePicker(
                      onValueChange: (value) =>
                          setState(() => _selectedWeight = value),
                      initialValue: _initialWeight,
                    ),
                  ],
                ),
                Column(
                  spacing: 8,
                  children: [
                    const SizedBox(height: 20),
                    Button(text: 'Submit', onTap: handleSubmit),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
