class LocationInfo {
  const LocationInfo({
    required this.city,
    required this.country,
    required this.latitude,
    required this.longitude,
  });

  factory LocationInfo.fromJson(Map<String, dynamic> json) => LocationInfo(
    city: json['city'] as String? ?? 'Unknown',
    country: json['country'] as String? ?? '',
    latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
    longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
  );

  final String city;
  final String country;
  final double latitude;
  final double longitude;
}

class EnvironmentCurrentResponse {
  const EnvironmentCurrentResponse({
    required this.location,
    required this.temperatureC,
    required this.humidityPct,
    required this.openweatherAqiCategory,
    required this.openweatherAqiLabel,
    required this.pm25UgM3,
    required this.airQualityAvailability,
    required this.weatherDescription,
    required this.observedAtUtc,
    required this.source,
    required this.environmentType,
    required this.cached,
    required this.scientificNote,
    required this.aqiCompatibilityNote,
  });

  factory EnvironmentCurrentResponse.fromJson(
    Map<String, dynamic> json,
  ) => EnvironmentCurrentResponse(
    location: LocationInfo.fromJson(
      json['location'] as Map<String, dynamic>? ?? const {},
    ),
    temperatureC: (json['temperature_c'] as num?)?.toDouble() ?? 0,
    humidityPct: (json['humidity_pct'] as num?)?.toDouble() ?? 0,
    openweatherAqiCategory: json['openweather_aqi_category'] as int?,
    openweatherAqiLabel: json['openweather_aqi_label'] as String?,
    pm25UgM3: (json['pm2_5_ug_m3'] as num?)?.toDouble(),
    airQualityAvailability:
        json['air_quality_availability'] as String? ?? 'UNAVAILABLE_UNCERTAIN',
    weatherDescription: json['weather_description'] as String? ?? 'Unavailable',
    observedAtUtc: json['observed_at_utc'] as String? ?? '',
    source: json['source'] as String? ?? 'OPENWEATHER',
    environmentType: json['environment_type'] as String? ?? 'OUTDOOR_ESTIMATE',
    cached: json['cached'] as bool? ?? false,
    scientificNote: json['scientific_note'] as String? ?? '',
    aqiCompatibilityNote: json['aqi_compatibility_note'] as String? ?? '',
  );

  final LocationInfo location;
  final double temperatureC;
  final double humidityPct;
  final int? openweatherAqiCategory;
  final String? openweatherAqiLabel;
  final double? pm25UgM3;
  final String airQualityAvailability;
  final String weatherDescription;
  final String observedAtUtc;
  final String source;
  final String environmentType;
  final bool cached;
  final String scientificNote;
  final String aqiCompatibilityNote;
}

class TeqsEvaluationResponse {
  const TeqsEvaluationResponse({
    required this.overallTeqsScore,
    required this.environmentalSubscores,
    required this.readinessSubscores,
    required this.mainLimiters,
    required this.shortExplanations,
    required this.modelStatus,
    required this.researchDisclaimer,
  });

  factory TeqsEvaluationResponse.fromJson(Map<String, dynamic> json) =>
      TeqsEvaluationResponse(
        overallTeqsScore: (json['overall_teqs_score'] as num?)?.toDouble() ?? 0,
        environmentalSubscores: _doubleMap(json['environmental_subscores']),
        readinessSubscores: _doubleMap(json['readiness_subscores']),
        mainLimiters: _stringList(json['main_limiters']),
        shortExplanations: _stringList(json['short_explanations']),
        modelStatus:
            json['model_status'] as String? ?? 'EXPERIMENTAL_UNVALIDATED',
        researchDisclaimer: json['research_disclaimer'] as String? ?? '',
      );

  final double overallTeqsScore;
  final Map<String, double> environmentalSubscores;
  final Map<String, double> readinessSubscores;
  final List<String> mainLimiters;
  final List<String> shortExplanations;
  final String modelStatus;
  final String researchDisclaimer;
}

class TimingEvaluationRequest {
  const TimingEvaluationRequest({
    required this.workoutType,
    required this.plannedDurationMin,
    required this.plannedIntensity,
    required this.environmentType,
    required this.temperatureC,
    required this.humidityPct,
    required this.environmentalDataSource,
    required this.sleepHours,
    required this.readiness,
    required this.mealTimingCategory,
    required this.experimentalTeqsScore,
  });

  Map<String, dynamic> toJson() => {
    'workout_type': workoutType,
    'planned_duration_min': plannedDurationMin,
    'planned_intensity_1_10': plannedIntensity,
    'environment_type': environmentType,
    'temperature_c': temperatureC,
    'humidity_pct': humidityPct,
    'environmental_data_source': environmentalDataSource,
    'sleep_hours': sleepHours,
    'readiness_1_5': readiness,
    'pre_workout_meal_timing_category': mealTimingCategory,
    'experimental_teqs_score': experimentalTeqsScore,
  };

  final String workoutType;
  final double plannedDurationMin;
  final double plannedIntensity;
  final String environmentType;
  final double temperatureC;
  final double humidityPct;
  final String environmentalDataSource;
  final double sleepHours;
  final double readiness;
  final String mealTimingCategory;
  final double experimentalTeqsScore;
}

class TimingPhaseGuidance {
  const TimingPhaseGuidance({
    required this.phase,
    required this.title,
    required this.guidance,
    required this.contextualFactors,
    required this.explanation,
    required this.evidenceStatus,
  });

  factory TimingPhaseGuidance.fromJson(Map<String, dynamic> json) =>
      TimingPhaseGuidance(
        phase: json['phase'] as String? ?? '',
        title: json['title'] as String? ?? '',
        guidance: _stringList(json['guidance']),
        contextualFactors: _stringList(json['contextual_factors']),
        explanation: json['explanation'] as String? ?? '',
        evidenceStatus:
            json['evidence_status'] as String? ??
            'EDUCATIONAL_PROTOTYPE_UNVALIDATED',
      );

  final String phase;
  final String title;
  final List<String> guidance;
  final List<String> contextualFactors;
  final String explanation;
  final String evidenceStatus;
}

class TimingEvaluationResponse {
  const TimingEvaluationResponse({
    required this.preWorkoutGuidance,
    required this.duringWorkoutGuidance,
    required this.postWorkoutGuidance,
    required this.appliedRules,
    required this.explanation,
    required this.evidenceStatus,
    required this.researchDisclaimer,
  });

  factory TimingEvaluationResponse.fromJson(Map<String, dynamic> json) =>
      TimingEvaluationResponse(
        preWorkoutGuidance: TimingPhaseGuidance.fromJson(
          json['pre_workout_guidance'] as Map<String, dynamic>? ?? const {},
        ),
        duringWorkoutGuidance: TimingPhaseGuidance.fromJson(
          json['during_workout_guidance'] as Map<String, dynamic>? ?? const {},
        ),
        postWorkoutGuidance: TimingPhaseGuidance.fromJson(
          json['post_workout_guidance'] as Map<String, dynamic>? ?? const {},
        ),
        appliedRules: _stringList(json['applied_rules']),
        explanation: json['explanation'] as String? ?? '',
        evidenceStatus:
            json['evidence_status'] as String? ?? 'EXPERIMENTAL_RULE_BASED',
        researchDisclaimer: json['research_disclaimer'] as String? ?? '',
      );

  final TimingPhaseGuidance preWorkoutGuidance;
  final TimingPhaseGuidance duringWorkoutGuidance;
  final TimingPhaseGuidance postWorkoutGuidance;
  final List<String> appliedRules;
  final String explanation;
  final String evidenceStatus;
  final String researchDisclaimer;
}

Map<String, double> _doubleMap(Object? value) {
  if (value is! Map) return const {};
  return value.map(
    (key, item) => MapEntry(key.toString(), (item as num?)?.toDouble() ?? 0),
  );
}

List<String> _stringList(Object? value) =>
    value is List ? value.map((item) => item.toString()).toList() : const [];
