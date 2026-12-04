import 'package:app/utils/enums.dart';

enum LanguagePreference with LabeledEnum {
  english('English');

  @override
  final String label;
  const LanguagePreference(this.label);
}

enum WeightPreference with LabeledEnum {
  kg('Kilogram (kg)'),
  lb('Pound (lb)'),
  st('Stone (st)');

  @override
  final String label;
  const WeightPreference(this.label);
}

enum DistancePreference with LabeledEnum {
  m('Meters (m)'),
  ft('Feet (ft)');

  @override
  final String label;
  const DistancePreference(this.label);
}

class MeasurementPreferences {
  const MeasurementPreferences({
    this.weight = WeightPreference.kg,
    this.distance = DistancePreference.m,
  });
  final WeightPreference weight;
  final DistancePreference distance;

  factory fromJson(Map<String, dynamic> json) {
    return MeasurementPreferences(
      weight: WeightPreference.values.byName(json['weight']),
      distance: DistancePreference.values.byName(json['distance']),
    );
  }

  Map<String, dynamic> toJson() {
    return {'weight': weight.name, 'distance': distance.name};
  }
}

class UserPreferences {
  const UserPreferences({
    this.language,
    this.measurements,
    this.minimumWeightIncrement,
  });

  final LanguagePreference? language;
  final MeasurementPreferences? measurements;
  final double? minimumWeightIncrement;

  factory fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      language: LanguagePreference.values.byName(json['language']),
      minimumWeightIncrement: double.tryParse(
        json['minimumWeightIncrement'].toString(),
      ),
      measurements: MeasurementPreferences.fromJson(json['measurements']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (language != null) 'language': language?.name,
      if (measurements != null) 'measurements': measurements?.toJson(),
      if (minimumWeightIncrement != null)
        'minimumWeightIncrement': minimumWeightIncrement,
    };
  }
}
