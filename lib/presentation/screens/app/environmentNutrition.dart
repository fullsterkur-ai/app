import 'dart:math' as math;

import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/models/environmentNutrition.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/numeric_input.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:app/presentation/widgets/loading.dart';
import 'package:app/presentation/widgets/select.dart';
import 'package:app/services/environment-nutrition.service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class EnvironmentNutritionScreen extends StatefulWidget {
  const EnvironmentNutritionScreen({super.key, this.service});

  final EnvironmentNutritionService? service;

  @override
  State<EnvironmentNutritionScreen> createState() =>
      _EnvironmentNutritionScreenState();
}

class _EnvironmentNutritionScreenState
    extends State<EnvironmentNutritionScreen> {
  static const _airOptions = <String, double>{
    'Fresh & clear': 30,
    'Normal': 50,
    'A bit dusty / traffic': 95,
    'Poor / smoky': 155,
  };

  static const _gymOptions = <String, String>{
    'Gym with AC': 'INDOOR_AC',
    'Gym without AC': 'INDOOR_NON_AC',
    'Covered / open-air': 'SEMI_OUTDOOR',
    'Outdoors': 'OUTDOOR',
  };

  static const _sleepQualityOptions = <String, double>{
    'Great': 5,
    'Good': 4,
    'Okay': 3,
    'Poor': 2,
    'Very bad': 1,
  };

  static const _energyOptions = <String, double>{
    'Fresh & ready': 5,
    'Good': 4,
    'Normal': 3,
    'A bit tired': 2,
    'Very tired': 1,
  };

  static const _workoutTypes = <String>[
    'Strength training',
    'Heavy lifting',
    'Bodybuilding',
    'Cardio / HIIT',
    'Full body workout',
  ];

  static const _effortOptions = <String, double>{
    'Light / easy': 4,
    'Medium': 6,
    'Hard': 8,
    'All-out / max': 10,
  };

  static const _mealOptions = <String, String>{
    'Empty stomach': 'FASTED_OR_EMPTY',
    'Under 1 hour ago': 'LESS_THAN_1_HOUR',
    '1 to 2 hours ago': '1_TO_2_HOURS',
    '2 to 4 hours ago': '2_TO_4_HOURS',
    'Over 4 hours ago': 'MORE_THAN_4_HOURS',
  };

  final _cityController = TextEditingController(text: 'Colombo');
  final _temperatureController = TextEditingController(text: '28');
  final _humidityController = TextEditingController(text: '70');
  final _sleepHoursController = TextEditingController(text: '7.5');
  final _durationController = TextEditingController(text: '75');

  String _airLabel = 'Normal';
  String _gymLabel = 'Gym without AC';
  String _sleepQualityLabel = 'Good';
  String _energyLabel = 'Good';
  String _workoutType = 'Strength training';
  String _effortLabel = 'Hard';
  String _mealLabel = '2 to 4 hours ago';

  EnvironmentNutritionService? _service;
  EnvironmentCurrentResponse? _environment;
  TeqsEvaluationResponse? _teqs;
  TimingEvaluationResponse? _timing;
  String? _error;
  bool _loadingEnvironment = false;
  bool _evaluating = false;

  EnvironmentNutritionService get _api =>
      _service ??= widget.service ?? EnvironmentNutritionService();

  @override
  void dispose() {
    for (final controller in [
      _cityController,
      _temperatureController,
      _humidityController,
      _sleepHoursController,
      _durationController,
    ]) {
      controller.dispose();
    }
    if (widget.service == null) {
      _service?.close();
    }
    super.dispose();
  }

  Future<void> _loadEnvironment() async {
    if (_loadingEnvironment || _evaluating) return;
    if (_cityController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your city first.');
      return;
    }
    setState(() {
      _loadingEnvironment = true;
      _environment = null;
      _error = null;
    });
    try {
      final environment = await _api.getCurrentEnvironment(
        city: _cityController.text,
        countryCode: 'LK',
      );
      if (!mounted) return;
      setState(() {
        _environment = environment;
        _temperatureController.text = environment.temperatureC.toString();
        _humidityController.text = environment.humidityPct.toString();
        _loadingEnvironment = false;
      });
    } on EnvironmentNutritionException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingEnvironment = false;
        _error = error.message;
      });
    }
  }

  Future<void> _evaluate() async {
    if (_evaluating || _loadingEnvironment) return;
    final temperature = double.tryParse(_temperatureController.text);
    final humidity = double.tryParse(_humidityController.text);
    final sleepHours = double.tryParse(_sleepHoursController.text);
    final duration = double.tryParse(_durationController.text);

    if (temperature == null || temperature < -10 || temperature > 60) {
      setState(() => _error = 'Temperature must be between -10 and 60 °C.');
      return;
    }
    if (humidity == null || humidity < 0 || humidity > 100) {
      setState(() => _error = 'Humidity must be between 0 and 100%.');
      return;
    }
    if (sleepHours == null || sleepHours < 0 || sleepHours > 24) {
      setState(() => _error = 'Sleep hours must be between 0 and 24.');
      return;
    }
    if (duration == null || duration <= 0 || duration > 360) {
      setState(() => _error = 'Workout time must be between 1 and 360 mins.');
      return;
    }

    setState(() {
      _evaluating = true;
      _error = null;
      _teqs = null;
      _timing = null;
    });

    try {
      final environment = _environment;
      final usesLoadedEnvironment =
          environment != null &&
          temperature == environment.temperatureC &&
          humidity == environment.humidityPct;
      final dataSource = usesLoadedEnvironment ? 'OPENWEATHER' : 'MANUAL';
      final snapshot = _EvaluatedSnapshot(
        temperatureC: temperature,
        humidityPct: humidity,
        airLabel: _airLabel,
        aqi: _airOptions[_airLabel] ?? 50,
        sleepHours: sleepHours,
        sleepQualityLabel: _sleepQualityLabel,
        sleepQuality: _sleepQualityOptions[_sleepQualityLabel] ?? 4,
        energyLabel: _energyLabel,
        readiness: _energyOptions[_energyLabel] ?? 4,
        workoutType: _workoutType,
        durationMin: duration,
        effortLabel: _effortLabel,
        intensity: _effortOptions[_effortLabel] ?? 8,
        gymLabel: _gymLabel,
        environmentType: _gymOptions[_gymLabel] ?? 'INDOOR_NON_AC',
        mealLabel: _mealLabel,
        mealCategory: _mealOptions[_mealLabel] ?? '2_TO_4_HOURS',
        dataSource: dataSource,
      );

      final teqs = await _api.evaluateTeqs({
        'temperature_c': snapshot.temperatureC,
        'humidity_pct': snapshot.humidityPct,
        'air_quality_index': snapshot.aqi,
        'sleep_hours': snapshot.sleepHours,
        'sleep_quality_1_5': snapshot.sleepQuality,
        'mood_readiness_1_5': snapshot.readiness,
        'environment_type': snapshot.environmentType,
        'environmental_data_source': snapshot.dataSource,
      });
      final timing = await _api.evaluateTiming(
        TimingEvaluationRequest(
          workoutType: snapshot.workoutType,
          plannedDurationMin: snapshot.durationMin,
          plannedIntensity: snapshot.intensity,
          environmentType: snapshot.environmentType,
          temperatureC: snapshot.temperatureC,
          humidityPct: snapshot.humidityPct,
          environmentalDataSource: snapshot.dataSource,
          sleepHours: snapshot.sleepHours,
          readiness: snapshot.readiness,
          mealTimingCategory: snapshot.mealCategory,
          experimentalTeqsScore: teqs.overallTeqsScore,
        ),
      );
      if (!mounted) return;
      setState(() {
        _teqs = teqs;
        _timing = timing;
        _evaluating = false;
      });
    } on EnvironmentNutritionException catch (error) {
      if (!mounted) return;
      setState(() {
        _evaluating = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                PrimaryHeading(text: 'Workout & Meal Guide'),
                TertiaryHeading(text: 'Weather & Gym'),
                AppContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      TextInput(
                        inputProperties: InputProperties(
                          label: 'City',
                          placeholder: 'Colombo',
                          controller: _cityController,
                        ),
                      ),
                      Button(
                        text: _loadingEnvironment
                            ? 'Getting weather...'
                            : 'Use current weather',
                        variant: ButtonVariant.secondary,
                        disabled: _loadingEnvironment || _evaluating,
                        onTap: _loadEnvironment,
                      ),
                      if (_environment != null)
                        Text(
                          '${_environment!.location.city}: '
                          '${_environment!.temperatureC.toStringAsFixed(1)} °C · '
                          '${_environment!.humidityPct.toStringAsFixed(0)}% humidity · '
                          '${_environment!.weatherDescription}',
                          style: TextStyle(color: AppColor.fonts.success),
                        ),
                      _twoCols(
                        NumericInput(
                          inputProperties: InputProperties(
                            label: 'Temp (°C)',
                            controller: _temperatureController,
                          ),
                        ),
                        NumericInput(
                          inputProperties: InputProperties(
                            label: 'Humidity (%)',
                            controller: _humidityController,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AppSelectField(
                  label: 'Where you train',
                  value: _gymLabel,
                  options: _gymOptions.keys.toList(),
                  onChanged: (v) => setState(() => _gymLabel = v),
                ),
                AppSelectField(
                  label: 'Air outside / in gym',
                  value: _airLabel,
                  options: _airOptions.keys.toList(),
                  onChanged: (v) => setState(() => _airLabel = v),
                ),
                TertiaryHeading(text: 'Sleep & Today’s Workout'),
                AppContainer(
                  child: _twoCols(
                    NumericInput(
                      inputProperties: InputProperties(
                        label: 'Hours slept',
                        controller: _sleepHoursController,
                      ),
                    ),
                    NumericInput(
                      inputProperties: InputProperties(
                        label: 'Workout (mins)',
                        controller: _durationController,
                      ),
                    ),
                  ),
                ),
                AppSelectField(
                  label: 'How did you sleep?',
                  value: _sleepQualityLabel,
                  options: _sleepQualityOptions.keys.toList(),
                  onChanged: (v) => setState(() => _sleepQualityLabel = v),
                ),
                AppSelectField(
                  label: 'How do you feel right now?',
                  value: _energyLabel,
                  options: _energyOptions.keys.toList(),
                  onChanged: (v) => setState(() => _energyLabel = v),
                ),
                AppSelectField(
                  label: 'Workout type',
                  value: _workoutType,
                  options: _workoutTypes,
                  onChanged: (v) => setState(() => _workoutType = v),
                ),
                AppSelectField(
                  label: 'How hard is this workout?',
                  value: _effortLabel,
                  options: _effortOptions.keys.toList(),
                  onChanged: (v) => setState(() => _effortLabel = v),
                ),
                AppSelectField(
                  label: 'When did you last eat a meal?',
                  value: _mealLabel,
                  options: _mealOptions.keys.toList(),
                  onChanged: (v) => setState(() => _mealLabel = v),
                ),
                Button(
                  text: _evaluating ? 'Checking...' : 'Show my plan',
                  disabled: _evaluating || _loadingEnvironment,
                  onTap: _evaluate,
                ),
                if (_error != null)
                  AppContainer(
                    child: Text(
                      _error!,
                      style: TextStyle(color: AppColor.fonts.danger),
                    ),
                  ),
                if (_evaluating)
                  AppContainer(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 12,
                      children: [
                        CircularLoadingWidget(radius: 10),
                        const Flexible(child: Text('Building your plan...')),
                      ],
                    ),
                  ),
                if (_teqs != null) _buildReadinessCard(_teqs!),
                if (_timing != null) _buildMealPlan(_timing!),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _twoCols(Widget left, Widget right) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 260) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [left, right],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(child: left),
            Expanded(child: right),
          ],
        );
      },
    );
  }

  Widget _buildReadinessCard(TeqsEvaluationResponse result) {
    final score = result.overallTeqsScore;
    final progressValue = (score / 100).clamp(0.0, 1.0);
    final scores = <String, double>{
      ...result.environmentalSubscores,
      ...result.readinessSubscores,
    };
    final limiterSet = result.mainLimiters.toSet();

    final (headline, headlineColor) = score >= 80
        ? ("You're good to go!", AppColor.fonts.success)
        : score >= 60
        ? ('Pace yourself & drink water', AppColor.fonts.warning)
        : ('Go easy & take longer breaks', AppColor.fonts.danger);

    final tip = result.mainLimiters.isEmpty
        ? 'Weather, sleep, and energy all look comfortable for your workout.'
        : 'Keep an eye on ${_formatLimiterList(result.mainLimiters)} today.';

    return AppContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          SecondaryHeading(text: 'Today’s Readiness'),
          Row(
            spacing: 16,
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 96,
                      height: 96,
                      child: CustomPaint(
                        key: const ValueKey('teqs-progress-ring'),
                        painter: _ScoreRingPainter(
                          progress: progressValue,
                          trackColor: AppColor.background,
                          progressColor: AppColor.primary,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          score.toStringAsFixed(0),
                          style: TextStyle(
                            color: AppColor.fonts.primary,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '/ 100',
                          style: TextStyle(
                            color: AppColor.fonts.secondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Text(
                      headline,
                      style: TextStyle(
                        color: headlineColor,
                        fontSize: AppFont.header.tertiary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      tip,
                      style: TextStyle(
                        color: AppColor.fonts.secondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 320 ? 2 : 1;
              final w = (constraints.maxWidth - (10 * (cols - 1))) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: scores.entries.map((entry) {
                  final meta = _factorMeta(entry.key);
                  final low = limiterSet.contains(entry.key);
                  return SizedBox(
                    width: w,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColor.background,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 6,
                          children: [
                            Row(
                              spacing: 6,
                              children: [
                                Icon(
                                  meta.icon,
                                  size: 14,
                                  color: low
                                      ? AppColor.fonts.warning
                                      : AppColor.primary,
                                ),
                                Expanded(child: Text(meta.label)),
                                Text(
                                  entry.value.toStringAsFixed(0),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: low
                                        ? AppColor.fonts.warning
                                        : AppColor.fonts.primary,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(
                              height: 5,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColor.secondary,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: (entry.value / 100).clamp(
                                      0.0,
                                      1.0,
                                    ),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: low
                                            ? AppColor.warning
                                            : AppColor.primary,
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                      child: const SizedBox.expand(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMealPlan(TimingEvaluationResponse result) {
    final specs = <_PhaseCardSpec>[
      _PhaseCardSpec(
        heading: 'Before workout',
        subtitle: 'Fuel up & hydrate',
        imageAsset: 'assets/images/nutrition/pre_training_carbs.jpg',
        icon: LucideIcons.wheat,
        accentColor: AppColor.primary,
        guidance: result.preWorkoutGuidance.guidance,
      ),
      _PhaseCardSpec(
        heading: 'During workout',
        subtitle: 'Stay cool & sip water',
        imageAsset: 'assets/images/nutrition/during_training_hydration.jpg',
        icon: LucideIcons.glass_water,
        accentColor: AppColor.info,
        guidance: result.duringWorkoutGuidance.guidance,
      ),
      _PhaseCardSpec(
        heading: 'After workout',
        subtitle: 'Recover & refuel',
        imageAsset: 'assets/images/nutrition/post_training_recovery.jpg',
        icon: LucideIcons.beef,
        accentColor: AppColor.fonts.success,
        guidance: result.postWorkoutGuidance.guidance,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        SecondaryHeading(text: 'What to Eat & Drink'),
        for (final spec in specs) _phaseCard(spec),
      ],
    );
  }

  Widget _phaseCard(_PhaseCardSpec spec) {
    final bullets = _simplifyGuidanceList(spec.guidance);
    return AppContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 120,
              width: double.infinity,
              child: Image.asset(
                spec.imageAsset,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => DecoratedBox(
                  decoration: const BoxDecoration(color: AppColor.background),
                  child: Center(
                    child: Icon(spec.icon, size: 28, color: spec.accentColor),
                  ),
                ),
              ),
            ),
          ),
          Row(
            spacing: 8,
            children: [
              Icon(spec.icon, size: 16, color: spec.accentColor),
              Expanded(child: SecondaryHeading(text: spec.heading)),
            ],
          ),
          Text(
            spec.subtitle,
            style: TextStyle(color: AppColor.fonts.secondary),
          ),
          for (final tip in bullets)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                const Text('•', style: TextStyle(color: AppColor.primary)),
                Expanded(
                  child: Text(
                    tip,
                    style: TextStyle(
                      color: AppColor.fonts.primary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _EvaluatedSnapshot {
  const _EvaluatedSnapshot({
    required this.temperatureC,
    required this.humidityPct,
    required this.airLabel,
    required this.aqi,
    required this.sleepHours,
    required this.sleepQualityLabel,
    required this.sleepQuality,
    required this.energyLabel,
    required this.readiness,
    required this.workoutType,
    required this.durationMin,
    required this.effortLabel,
    required this.intensity,
    required this.gymLabel,
    required this.environmentType,
    required this.mealLabel,
    required this.mealCategory,
    required this.dataSource,
  });

  final double temperatureC;
  final double humidityPct;
  final String airLabel;
  final double aqi;
  final double sleepHours;
  final String sleepQualityLabel;
  final double sleepQuality;
  final String energyLabel;
  final double readiness;
  final String workoutType;
  final double durationMin;
  final String effortLabel;
  final double intensity;
  final String gymLabel;
  final String environmentType;
  final String mealLabel;
  final String mealCategory;
  final String dataSource;
}

class _PhaseCardSpec {
  const _PhaseCardSpec({
    required this.heading,
    required this.subtitle,
    required this.imageAsset,
    required this.icon,
    required this.accentColor,
    required this.guidance,
  });

  final String heading;
  final String subtitle;
  final String imageAsset;
  final IconData icon;
  final Color accentColor;
  final List<String> guidance;
}

({IconData icon, String label}) _factorMeta(String key) => switch (key) {
  'temperature' => (icon: LucideIcons.thermometer, label: 'Heat'),
  'humidity' => (icon: LucideIcons.droplets, label: 'Humidity'),
  'air_quality' => (icon: LucideIcons.wind, label: 'Air'),
  'sleep_duration' => (icon: LucideIcons.moon, label: 'Sleep time'),
  'sleep_quality' => (icon: LucideIcons.bed, label: 'Sleep'),
  'mood_readiness' => (icon: LucideIcons.battery, label: 'Energy'),
  _ => (icon: LucideIcons.info, label: key.replaceAll('_', ' ')),
};

String _formatLimiterList(List<String> keys) {
  final labels = keys
      .map((key) => _factorMeta(key).label.toLowerCase())
      .toList();
  if (labels.length == 1) return labels.first;
  if (labels.length == 2) return '${labels[0]} and ${labels[1]}';
  final head = labels.sublist(0, labels.length - 1).join(', ');
  return '$head, and ${labels.last}';
}

List<String> _simplifyGuidanceList(List<String> items) {
  return items.take(3).map(_simplifyGuidanceItem).toList();
}

String _simplifyGuidanceItem(String raw) {
  const rewrites = <(String, String)>[
    (
      'Maintain baseline fluid readiness before training',
      'Drink a glass or two of water before your workout so you start fresh.',
    ),
    (
      'your last meal was remote or you are training fasted',
      'Grab a quick light snack (like a banana or toast) 30–60 mins before starting.',
    ),
    (
      'a meal was consumed recently (<1 hour)',
      'Keep food light right before gym — skip heavy, oily meals for now.',
    ),
    (
      'In warm and humid settings, sweat rates increase',
      'Sip water between sets and stand near a fan or open air to cool down.',
    ),
    (
      'In warm ambient settings, sweat rates increase',
      'Sip water between sets and rest in a cool spot.',
    ),
    (
      'In warm and humid',
      'Keep extra water with you since it feels warm and humid.',
    ),
    ('In warm ', 'Keep extra water nearby since it is warm today.'),
    (
      'For high-intensity exertion (intensity',
      'Have some carbs earlier in the day so you have plenty of energy for heavy sets.',
    ),
    (
      'With reduced sleep or readiness, perceived exertion',
      'Stick to water and light food instead of too much caffeine when tired.',
    ),
    (
      'Keep water or fluids readily accessible',
      'Keep your water bottle close and drink whenever you feel thirsty.',
    ),
    (
      'In an indoor air-conditioned facility, outdoor OpenWeather',
      'Drink water regularly even if the AC makes you feel less thirsty.',
    ),
    (
      'Although this session is in an indoor air-conditioned setting',
      'Drink water between sets even with the AC on.',
    ),
    (
      'In climate-controlled air conditioning',
      'AC can hide thirst, so take small sips between sets.',
    ),
    (
      'Outdoor OpenWeather temperature and humidity estimates do not measure',
      'Pay attention to how warm your gym actually feels inside.',
    ),
    (
      'Carbohydrate context: For brief sessions',
      'Plain water is plenty for shorter workouts.',
    ),
    (
      'For extended training of 75 minutes or longer',
      'Since you are training 75+ mins, bring a sports drink or quick fruit snack.',
    ),
    (
      'cumulative prototype environmental and readiness indicators are sub-optimal',
      'Weights might feel heavier today — take an extra 30–60s rest between sets.',
    ),
    (
      'Plan a balanced recovery meal or snack',
      'Eat a good meal with protein and carbs (like chicken, eggs, fish, or dhal with rice).',
    ),
    (
      'Rehydrate gradually after exercise',
      'Keep drinking water steadily over the next couple of hours.',
    ),
    (
      'include normal dietary sodium/electrolytes',
      'Have normal salted food or electrolytes after sweating a lot.',
    ),
    (
      'prioritize carbohydrate-containing whole foods in your post-training meal',
      'Include rice, bread, oats, or fruit in your next meal to recharge.',
    ),
    (
      'prioritize restorative nutrition and adequate sleep',
      'Eat well and get a full night of sleep tonight to recover.',
    ),
  ];

  for (final (needle, replacement) in rewrites) {
    if (raw.contains(needle)) return replacement;
  }
  return raw;
}

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 9.0;
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final arcPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}
