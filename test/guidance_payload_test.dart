import 'package:app/services/athlete_diary.dart';
import 'package:app/services/nutrition_plan.dart';
import 'package:flutter_test/flutter_test.dart';

/// Verifies that the training-environment readings logged on the Environment
/// screen are fed into the nutrition-plan payload, so the recommendation engine
/// receives the real measured-indoor or outdoor-estimate conditions (and falls
/// back to the gym preference when nothing has been logged yet).
void main() {
  AthleteDiary diaryWith(Map<String, dynamic> data) =>
      AthleteDiary((_) async {}, data, (_) async => <String, dynamic>{});

  String iso(DateTime t) => t.toUtc().toIso8601String();

  test('payload uses the most recent environment reading', () {
    final diary = diaryWith({
      'environment': [
        {
          'time': iso(DateTime.now().subtract(const Duration(hours: 2))),
          'environmentType': 'OUTDOOR',
          'temperatureC': 31.0,
          'humidityPct': 80.0,
          'dataSource': 'OPENWEATHER',
          'measured': false,
        },
        {
          'time': iso(DateTime.now()),
          'environmentType': 'INDOOR_AC',
          'temperatureC': 24.0,
          'humidityPct': 55.0,
          'dataSource': 'SENSOR',
          'measured': true,
        },
      ],
    });

    final payload = guidancePayload(diary);
    expect(payload['environment_type'], 'INDOOR_AC');
    expect(payload['temperature_c'], 24.0);
    expect(payload['humidity_pct'], 55.0);
    expect(payload['environmental_data_source'], 'SENSOR');
  });

  test('an outdoor estimate reading flows through as OPENWEATHER', () {
    final diary = diaryWith({
      'environment': [
        {
          'time': iso(DateTime.now()),
          'environmentType': 'OUTDOOR',
          'temperatureC': 30.0,
          'humidityPct': 78.0,
          'dataSource': 'OPENWEATHER',
          'measured': false,
        },
      ],
    });

    final payload = guidancePayload(diary);
    expect(payload['environment_type'], 'OUTDOOR');
    expect(payload['temperature_c'], 30.0);
    expect(payload['humidity_pct'], 78.0);
    expect(payload['environmental_data_source'], 'OPENWEATHER');
  });

  test(
    'falls back to the gym preference + gymTemperature when nothing logged',
    () {
      final payload = guidancePayload(
        diaryWith({'gym': 'Indoor AC', 'gymTemperature': 26}),
      );
      expect(payload['environment_type'], 'INDOOR_AC');
      expect(payload['temperature_c'], 26);
      expect(payload['environmental_data_source'], 'MANUAL');
      expect(payload.containsKey('humidity_pct'), isFalse);
    },
  );

  test('a non-AC gym with no reading sends no temperature', () {
    final payload = guidancePayload(diaryWith({'gym': 'Indoor non-AC'}));
    expect(payload['environment_type'], 'INDOOR_NON_AC');
    expect(payload.containsKey('temperature_c'), isFalse);
    expect(payload.containsKey('environmental_data_source'), isFalse);
  });

  test('a reading older than a day no longer describes the session', () {
    final payload = guidancePayload(
      diaryWith({
        'gym': 'Indoor non-AC',
        'environment': [
          {
            'time': iso(DateTime.now().subtract(const Duration(days: 6))),
            'environmentType': 'OUTDOOR',
            'temperatureC': 31.0,
            'humidityPct': 80.0,
            'dataSource': 'OPENWEATHER',
            'measured': false,
          },
        ],
      }),
    );
    expect(payload['environment_type'], 'INDOOR_NON_AC');
    expect(payload.containsKey('temperature_c'), isFalse);
  });

  test('saving conditions asks for a fresh plan', () async {
    final persisted = <Entry>[];
    final diary = AthleteDiary(
      (data) async => persisted.add(Map<String, dynamic>.from(data)),
      <String, dynamic>{},
      (_) async => <String, dynamic>{},
    );

    await diary.add('environment', [
      {
        'time': iso(DateTime.now()),
        'environmentType': 'OUTDOOR',
        'temperatureC': 31.0,
        'humidityPct': 80.0,
        'dataSource': 'OPENWEATHER',
        'measured': false,
      },
    ]);

    // The reading only reaches the recommendation engine through a plan
    // request, so logging one has to mark the plan stale.
    expect(persisted.first['planRefreshPending'], isTrue);
  });
}
