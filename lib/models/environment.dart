/// Models for the C4 training-environment feature.
///
/// Two kinds of environment data are kept deliberately separate, because the
/// research needs to tell them apart:
///   * OUTDOOR weather, fetched as an estimate from OpenWeather for a city.
///   * INDOOR conditions, measured by the athlete with their own thermometer
///     / hygrometer and typed in by hand.
/// Every saved reading records which one it is (see [EnvironmentReading]).

/// Valid training-environment classifications accepted by the backend
/// (TEQS / timing `environment_type`).
class EnvironmentType {
  static const indoorAc = 'INDOOR_AC';
  static const indoorNonAc = 'INDOOR_NON_AC';
  static const semiOutdoor = 'SEMI_OUTDOOR';
  static const outdoor = 'OUTDOOR';

  static const all = [indoorAc, indoorNonAc, semiOutdoor, outdoor];

  static bool isIndoor(String type) => type == indoorAc || type == indoorNonAc;

  /// A short, athlete-friendly label for a classification.
  static String label(String type) => switch (type) {
    indoorAc => 'Indoor (air-conditioned)',
    indoorNonAc => 'Indoor (no AC)',
    semiOutdoor => 'Semi-outdoor',
    outdoor => 'Outdoor',
    _ => type,
  };

  static String fromLabel(String label) => switch (label) {
    'Indoor (air-conditioned)' => indoorAc,
    'Indoor (no AC)' => indoorNonAc,
    'Semi-outdoor' => semiOutdoor,
    'Outdoor' => outdoor,
    _ => indoorNonAc,
  };
}

/// Validated source of the environment numbers (backend
/// `environmental_data_source`).
class EnvironmentDataSource {
  static const openweather = 'OPENWEATHER';
  static const sensor = 'SENSOR';
  static const manual = 'MANUAL';
  static const notSpecified = 'NOT_SPECIFIED';
}

/// Where the OpenWeather estimate was observed.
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

  String get label => country.isEmpty ? city : '$city, $country';
}

/// Current OUTDOOR weather for a city, as returned by the environment service.
///
/// This is always an estimate (`environmentType` defaults to
/// `OUTDOOR_ESTIMATE`) and is never presented as a measured indoor reading.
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
  });

  factory EnvironmentCurrentResponse.fromJson(
    Map<String, dynamic> json,
  ) => EnvironmentCurrentResponse(
    location: LocationInfo.fromJson(
      json['location'] as Map<String, dynamic>? ?? const {},
    ),
    temperatureC: (json['temperature_c'] as num?)?.toDouble() ?? 0,
    humidityPct: (json['humidity_pct'] as num?)?.toDouble() ?? 0,
    openweatherAqiCategory: (json['openweather_aqi_category'] as num?)?.toInt(),
    openweatherAqiLabel: json['openweather_aqi_label'] as String?,
    pm25UgM3: (json['pm2_5_ug_m3'] as num?)?.toDouble(),
    airQualityAvailability:
        json['air_quality_availability'] as String? ?? 'UNAVAILABLE_UNCERTAIN',
    weatherDescription: json['weather_description'] as String? ?? 'Unavailable',
    observedAtUtc: json['observed_at_utc'] as String? ?? '',
    source: json['source'] as String? ?? 'OPENWEATHER',
    environmentType: json['environment_type'] as String? ?? 'OUTDOOR_ESTIMATE',
    cached: json['cached'] as bool? ?? false,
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

  /// True when the service actually had an air-quality reading to share.
  bool get hasAirQuality =>
      openweatherAqiCategory != null &&
      airQualityAvailability != 'UNAVAILABLE_UNCERTAIN';
}

/// One saved environment reading, stored in the athlete diary under
/// `environment`. The [measured] flag is the key distinction the research
/// cares about: measured-indoor vs outdoor-estimate.
class EnvironmentReading {
  const EnvironmentReading({
    required this.time,
    required this.environmentType,
    required this.dataSource,
    required this.temperatureC,
    required this.humidityPct,
    required this.measured,
    this.airQualityIndex,
    this.city,
  });

  factory EnvironmentReading.fromMap(Map<String, dynamic> map) =>
      EnvironmentReading(
        time: DateTime.parse(map['time'] as String),
        environmentType: map['environmentType'] as String? ?? 'INDOOR_NON_AC',
        dataSource:
            map['dataSource'] as String? ?? EnvironmentDataSource.notSpecified,
        temperatureC: (map['temperatureC'] as num?)?.toDouble() ?? 0,
        humidityPct: (map['humidityPct'] as num?)?.toDouble() ?? 0,
        measured: map['measured'] as bool? ?? false,
        airQualityIndex: (map['airQualityIndex'] as num?)?.toDouble(),
        city: map['city'] as String?,
      );

  final DateTime time;
  final String environmentType;
  final String dataSource;
  final double temperatureC;
  final double humidityPct;

  /// True when this is a measured indoor reading; false for an outdoor
  /// estimate. Shown to the athlete so the two are never confused.
  final bool measured;
  final double? airQualityIndex;
  final String? city;

  /// Human-readable provenance, e.g. "Measured indoors" or
  /// "Outdoor estimate from OpenWeather".
  String get provenance =>
      measured ? 'Measured indoors' : 'Outdoor estimate from OpenWeather';

  Map<String, dynamic> toMap() => {
    'time': time.toUtc().toIso8601String(),
    'environmentType': environmentType,
    'dataSource': dataSource,
    'temperatureC': temperatureC,
    'humidityPct': humidityPct,
    'measured': measured,
    if (airQualityIndex != null) 'airQualityIndex': airQualityIndex,
    if (city != null && city!.isNotEmpty) 'city': city,
  };
}
