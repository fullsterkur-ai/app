import 'package:app/core/clients/api.dart';

import 'athlete_diary.dart';

double? _moodScale(String? value) => switch (value) {
  'Drained' || 'Awful' => 1.0,
  'Low' => 2.0,
  'Okay' => 3.0,
  'Good' => 4.0,
  'Great' || 'Fired up' => 5.0,
  _ => null,
};

/// What to search the food catalogue for when the plan says [option]:
/// "Tuna / Grilled Fish" is looked up as "Tuna", "White or Red Rice" as
/// "White Rice".
String foodQuery(String option) => option
    .split('(')
    .first
    .split('/')
    .first
    .replaceFirst(RegExp(r' or \w+(?= )'), '')
    .trim();

Map<String, dynamic> guidancePayload(AthleteDiary diary) {
  final now = DateTime.now();
  // Prefer the most recent reading logged on the Environment screen — it
  // distinguishes measured-indoor conditions from an outdoor-weather estimate.
  // Fall back to the gym preference when no conditions have been logged yet.
  // Only today's conditions describe today's session. Without a cutoff, one
  // outdoor reading would keep reporting that weather for every session after
  // it, however long ago it was taken.
  final envReadings = [...diary.entries('environment')]
    ..sort((a, b) => entryTime(b).compareTo(entryTime(a)));
  final envReading = envReadings
      .where((e) => now.difference(entryTime(e)).inHours < 24)
      .firstOrNull;
  final environment =
      (envReading?['environmentType'] as String?) ??
      {
        'Indoor AC': 'INDOOR_AC',
        'Indoor non-AC': 'INDOOR_NON_AC',
        'Semi-outdoor': 'SEMI_OUTDOOR',
        'Outdoor': 'OUTDOOR',
      }[diary.data['gym']] ??
      'INDOOR_NON_AC';
  final envTemp =
      (envReading?['temperatureC'] as num?) ??
      (environment == 'INDOOR_AC'
          ? diary.data['gymTemperature'] as num?
          : null);
  final envHumidity = envReading?['humidityPct'] as num?;
  final envSource =
      (envReading?['dataSource'] as String?) ??
      ((environment == 'INDOOR_AC' && diary.data['gymTemperature'] != null)
          ? 'MANUAL'
          : null);
  final nights = [...diary.entries('sleep')]
    ..sort((a, b) => entryTime(b).compareTo(entryTime(a)));
  final night = nights
      .where(
        (n) =>
            now.difference(entryTime(n)).inHours >= 0 &&
            now.difference(entryTime(n)).inHours < 24,
      )
      .firstOrNull;
  final hours = night == null
      ? null
      : entryTime(night).difference(DateTime.parse(night['start'])).inMinutes /
            60;
  final bw = diary.data['bodyWeightKg'];
  final moodScore = _moodScale(diary.mood(now));
  final lastMealDay = diary.data['lastMealTimingDay'];
  final lastMealCat = lastMealDay == dayKey(now)
      ? diary.data['lastMealTiming']
      : null;

  return <String, dynamic>{
    'now_utc': now.toUtc().toIso8601String(),
    if (bw is num && bw >= 30 && bw <= 250) 'body_weight_kg': bw.toDouble(),
    if (hours != null && hours >= 0 && hours <= 24) 'sleep_hours': hours,
    if (night != null) 'sleep_quality': night['quality'],
    if (moodScore != null) 'mood_1_5': moodScore,
    if (lastMealCat is String && lastMealCat.isNotEmpty)
      'last_meal_timing_category': lastMealCat,
    'full_day_nutrition': diary.data['fullDay'] == true,
    'environment_type': environment,
    'update_reason': diary.data['planUpdateReason'],
    'reminder_responses': [
      for (final r in diary.entries('reminders'))
        if (r['responseStatus'] != null)
          {
            'id': r['id'],
            'target_id': r['requirement'],
            'action': r['responseStatus'],
            'responded_at': r['respondedAt'],
            'scheduled': r['responseScheduled'],
          },
    ],
    if (envTemp != null) 'temperature_c': envTemp,
    if (envHumidity != null) 'humidity_pct': envHumidity,
    if (envSource != null) 'environmental_data_source': envSource,
    'dietary_preferences': diary.data['diet'],
    'allergies': diary.data['allergies'],
    'disliked_foods': diary.data['dislikes'],
    'recorded_foods': [
      for (final f in diary.entries('foods'))
        {
          'id': f['id'],
          'name': f['name'],
          'grams': f['grams'],
          'time_utc': f['time'],
          'carbs_per_100g': f['per100']?['carbs'],
          'protein_per_100g': f['per100']?['protein'],
          'fat_per_100g': f['per100']?['fat'],
          'source': f['source'],
        },
    ],
    'recorded_drinks': [
      for (final d in diary.entries('drinks'))
        {
          'id': d['id'],
          'ml': d['ml'],
          'count': d['count'],
          'drink_type': d['type'],
          'time_utc': d['time'],
        },
    ],
    'sessions': [
      for (final w in diary.workouts)
        if (w['id'] != null &&
            w['name'] != null &&
            w['time'] != null &&
            w['duration'] is num &&
            w['intensity'] is num)
          {
            'session_id': w['id'],
            'name': w['name'],
            'workout_type': w['type'] ?? 'Strength training',
            'start_time_utc': w['time'],
            'duration_min': w['duration'],
            'planned_intensity_1_10': w['intensity'],
            'completed': w['completed'] == true,
            if (diary.data['sessionEfforts']?[w['id']] is num)
              'actual_session_rpe':
                  (diary.data['sessionEfforts'][w['id']] as num).toDouble(),
          },
    ],
  };
}

Future<Entry> requestNutritionPlan(Entry payload) async {
  final client = ApiClient();
  final response = await client.post(
    '/environment-nutrition/recommendations/plan',
    body: payload,
  );
  if (!response.success) throw StateError('Recommendations unavailable');
  return Map<String, dynamic>.from(response.apiResponseBody);
}
