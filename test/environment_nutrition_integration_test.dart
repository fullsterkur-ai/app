import 'dart:convert';

import 'package:app/core/api_response.dart';
import 'package:app/core/clients/api.dart';
import 'package:app/models/environmentNutrition.dart';
import 'package:app/presentation/screens/app/index.dart';
import 'package:app/presentation/screens/app/recovery.dart';
import 'package:app/presentation/screens/app/training.dart';
import 'package:app/presentation/screens/diary/common.dart';
import 'package:app/presentation/screens/diary/sleep.dart';
import 'package:app/services/environment-nutrition.service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _FakeApiClient implements ApiClient {
  _FakeApiClient(this._responder);

  final ApiResponse Function(String method, String path) _responder;

  @override
  Future<ApiResponse> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => _responder(method, path);

  @override
  Future<ApiResponse> get(String path, {Map<String, String>? headers}) =>
      request('GET', path, headers: headers);

  @override
  Future<ApiResponse> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) => request('POST', path, body: body, headers: headers);

  @override
  Future<ApiResponse> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) => request('PUT', path, body: body, headers: headers);

  @override
  Future<ApiResponse> patch(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) => request('PATCH', path, body: body, headers: headers);

  @override
  Future<ApiResponse> delete(String path, {Map<String, String>? headers}) =>
      request('DELETE', path, headers: headers);
}

Widget _diaryTestApp(AthleteDiary diary, Widget child, {double scale = 1.0}) =>
    MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Scaffold(
          body: DiaryScope(diary: diary, child: child),
        ),
      ),
    );

void main() {
  testWidgets('HomeScreen renders cleanly at 320px width and 1.4x text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final diary = AthleteDiary((_) async {}, {
      'onboarded': true,
      'gym': 'Indoor AC',
      'gymTemperature': 22,
    }, (_) async => {'all_targets': []});

    await tester.pumpWidget(
      _diaryTestApp(diary, const HomeScreen(), scale: 1.4),
    );
    await tester.pumpAndSettle();

    expect(find.text('How do you feel today?'), findsOneWidget);
    expect(find.text('Drained'), findsOneWidget);
    expect(find.text('Great'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Indoor AC gym'), 250);
    expect(find.text('Indoor AC gym'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Home mood syncs with Sleep morning check-in without asking twice',
    (tester) async {
      final now = DateTime.now();
      final diary = AthleteDiary((_) async {}, {
        'bedtime': now
            .subtract(const Duration(hours: 7))
            .toUtc()
            .toIso8601String(),
        'wake': now.toUtc().toIso8601String(),
        ...AthleteDiary((_) async {}).moodPatch(now, 'Good'),
      }, (_) async => {'all_targets': []});

      await tester.pumpWidget(_diaryTestApp(diary, const SleepScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Morning mood · Good'), findsOneWidget);
      expect(find.text('How are you feeling today?'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('TrainingScreen and RecoveryScreen render cleanly on mobile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final diary = AthleteDiary((_) async {}, {
      'onboarded': true,
    }, (_) async => {'all_targets': []});

    await tester.pumpWidget(_diaryTestApp(diary, const TrainingScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Barbell Bench Press'), findsOneWidget);
    expect(find.text('Finish Workout'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_diaryTestApp(diary, const RecoveryScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Post-Workout Hydration'), findsOneWidget);
    expect(
      find.text('Remaining now: 30 g protein + 55 g carbs'),
      findsOneWidget,
    );
    expect(find.text('Remaining now: 30 g protein + 55 g carbs'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Recovery Next Session Plan adapts to player logged water and food',
    (tester) async {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final hydratedFedDiary = AthleteDiary((_) async {}, {
        'onboarded': true,
        'drinks': [
          {'id': 'd1', 'ml': 500, 'count': 5, 'type': 'Water', 'time': nowIso},
        ],
        'foods': [
          {
            'id': 'f1',
            'name': 'Chicken & Rice',
            'grams': 300,
            'protein': 35,
            'carbs': 60,
            'time': nowIso,
          },
        ],
      }, (_) async => {'all_targets': []});

      await tester.pumpWidget(
        _diaryTestApp(hydratedFedDiary, const RecoveryScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Recovery meal target met'), findsOneWidget);
      expect(
        find.textContaining('2.5 L logged · Hydration on track'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Recovery Next Session Plan adapts to player logged water and food', (
    tester,
  ) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final hydratedFedDiary = AthleteDiary(
      (_) async {},
      {
        'onboarded': true,
        'drinks': [
          {'id': 'd1', 'ml': 500, 'count': 5, 'type': 'Water', 'time': nowIso},
        ],
        'foods': [
          {
            'id': 'f1',
            'name': 'Chicken & Rice',
            'grams': 300,
            'protein': 35,
            'carbs': 60,
            'time': nowIso,
          },
        ],
      },
      (_) async => {'all_targets': []},
    );

    await tester.pumpWidget(
      _diaryTestApp(hydratedFedDiary, const RecoveryScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recovery meal target met'), findsOneWidget);
    expect(
      find.textContaining('2.5 L logged · Hydration on track'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  test('service parses BFF error messages cleanly', () async {
    final service = EnvironmentNutritionService(
      client: _FakeApiClient(
        (_, _) => ApiResponse(
          jsonEncode({
            'success': false,
            'statusMessage': 'Bad Gateway',
            'body': 'Outdoor environment service unavailable',
          }),
          502,
          null,
        ),
      ),
    );

    await expectLater(
      service.getCurrentEnvironment(city: 'Colombo'),
      throwsA(
        isA<EnvironmentNutritionException>().having(
          (error) => error.message,
          'message',
          'Outdoor environment service unavailable',
        ),
      ),
    );
  });

  test('service serializes requests and parses timing response', () async {
    final service = EnvironmentNutritionService(
      client: _FakeApiClient(
        (method, path) => ApiResponse(
          jsonEncode({
            'success': true,
            'statusMessage': 'OK',
            'body': {
              'pre_workout_guidance': {
                'phase': 'PRE_WORKOUT',
                'title': 'Pre-Workout Preparation',
                'guidance': ['Pre-hydrate before training.'],
                'contextual_factors': ['baseline_hydration'],
                'explanation': 'Pre-workout rationale.',
                'evidence_status': 'EDUCATIONAL_PROTOTYPE_UNVALIDATED',
              },
              'during_workout_guidance': {
                'phase': 'DURING_WORKOUT',
                'title': 'Intra-Workout Hydration',
                'guidance': ['Sip water regularly.'],
                'contextual_factors': ['baseline_fluid_access'],
                'explanation': 'During-workout rationale.',
                'evidence_status': 'EDUCATIONAL_PROTOTYPE_UNVALIDATED',
              },
              'post_workout_guidance': {
                'phase': 'POST_WORKOUT',
                'title': 'Post-Workout Recovery',
                'guidance': ['Eat protein and carbohydrates.'],
                'contextual_factors': ['protein_synthesis'],
                'explanation': 'Post-workout rationale.',
                'evidence_status': 'EDUCATIONAL_PROTOTYPE_UNVALIDATED',
              },
              'applied_rules': ['RULE_BASELINE_HYDRATION'],
              'explanation': 'Guidance generated.',
              'evidence_status': 'EXPERIMENTAL_RULE_BASED',
              'research_disclaimer': 'Prototype disclaimer.',
            },
          }),
          200,
          null,
        ),
      ),
    );

    final result = await service.evaluateTiming(
      const TimingEvaluationRequest(
        workoutType: 'Mixed Strength',
        plannedDurationMin: 60,
        plannedIntensity: 7,
        environmentType: 'INDOOR_NON_AC',
        temperatureC: 29,
        humidityPct: 72,
        environmentalDataSource: 'USER_ENTERED',
        sleepHours: 7.5,
        readiness: 4,
        mealTimingCategory: '1_TO_2_HOURS',
        experimentalTeqsScore: 80,
      ),
    );

    expect(result.appliedRules, contains('RULE_BASELINE_HYDRATION'));
    expect(result.preWorkoutGuidance.guidance, isNotEmpty);
  });

  test('ApiResponse.fromHttpResponse decodes UTF-8 JSON accurately', () {
    final httpResponse = http.Response.bytes(
      utf8.encode(
        jsonEncode({
          'success': true,
          'statusMessage': 'OK',
          'body': {'explanation': 'Duration ≥ 75 min at ≥ 28.0°C'},
        }),
      ),
      200,
      headers: {'content-type': 'application/json'},
      reasonPhrase: 'OK',
    );

    final apiResponse = ApiResponse.fromHttpResponse(httpResponse);
    expect(apiResponse.success, isTrue);
    expect(
      (apiResponse.apiResponseBody as Map<String, dynamic>)['explanation'],
      'Duration ≥ 75 min at ≥ 28.0°C',
    );
  });
}
