import 'package:app/presentation/screens/diary/nutrition.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:app/services/nutrition_plan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_root.dart';

/// Covers the Before / Now / After nutrition screen and the payload contract
/// that makes its recommendations respond dynamically. The engine itself runs
/// server-side, so here we verify (1) the three phases render and switch, and
/// (2) [guidancePayload] actually carries the quick-bite food, hydration
/// intake, workout timing and pre-workout predicted intensity the plan depends
/// on. No network is hit.
void main() {
  AthleteDiary makeDiary([Entry? initial]) => AthleteDiary(
    (data) async {},
    initial ?? {},
    (payload) async => {'all_targets': <Entry>[]},
  );

  Future<void> pumpNutrition(
    WidgetTester tester,
    AthleteDiary diary, {
    int initialPhase = 0,
  }) async {
    await tester.pumpWidget(
      appRoot(
        DiaryScope(
          diary: diary,
          child: NutritionScreen(initialPhase: initialPhase),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('renders Before / Now / After phases and switches', (
    tester,
  ) async {
    final diary = makeDiary();
    await pumpNutrition(tester, diary);

    expect(find.text('Before'), findsOneWidget);
    expect(find.text('Now'), findsOneWidget);
    expect(find.text('After'), findsOneWidget);
    expect(find.text('Before your workout'), findsOneWidget);

    await tester.tap(find.text('After'));
    await tester.pump();
    expect(find.text('After your workout'), findsOneWidget);

    await tester.tap(find.text('Now'));
    await tester.pump();
    expect(find.text('During your workout'), findsOneWidget);

    expect(tester.takeException(), isNull);

    // Cancel the in-screen refresh timer before the test ends.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('adding today\'s workout saves a session the plan can use', (
    tester,
  ) async {
    final diary = makeDiary();
    await pumpNutrition(tester, diary);

    expect(find.text('When do you train today?'), findsOneWidget);
    await tester.tap(find.text("Add today's workout"));
    await tester.pumpAndSettle();

    await tester.tap(find.text('45 min'));
    await tester.tap(find.text('Hard'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(diary.workouts, hasLength(1));
    final session = diary.workouts.single;
    expect(session['duration'], 45);
    expect(session['intensity'], 7);
    // The plan payload only sends sessions with these fields set.
    final sessions = guidancePayload(diary)['sessions'] as List;
    expect(sessions, hasLength(1));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('recovery shortcut opens the After phase directly', (
    tester,
  ) async {
    final diary = makeDiary();
    await pumpNutrition(tester, diary, initialPhase: 2);

    expect(find.text('After your workout'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });

  test('a food chip searches for a food the catalogue can find', () {
    expect(foodQuery('White or Red Rice'), 'White Rice');
    expect(foodQuery('Tuna / Grilled Fish'), 'Tuna');
    expect(foodQuery('Boiled Eggs (2–3)'), 'Boiled Eggs');
  });

  test(
    'payload carries quick-bite food, hydration and workout for NOW/AFTER',
    () {
      final now = DateTime.now();
      final diary = makeDiary({
        'bodyWeightKg': 72,
        'gym': 'Outdoor',
        'foods': [
          {
            'id': 'f1',
            'name': 'Banana',
            'grams': 120.0,
            'carbs': 27.4,
            'time': now.toUtc().toIso8601String(),
          },
        ],
        'drinks': [
          {
            'id': 'd1',
            'ml': 500,
            'count': 1,
            'type': 'Sports drink',
            'time': now.toUtc().toIso8601String(),
          },
        ],
        'workouts': [
          {
            'id': 'w1',
            'name': 'Leg day',
            'type': 'Strength training',
            'time': now.add(const Duration(hours: 1)).toUtc().toIso8601String(),
            'duration': 60,
            'intensity': 8, // pre-workout predicted intensity (predicted RPE)
          },
        ],
      });

      final payload = guidancePayload(diary);

      final foods = payload['recorded_foods'] as List;
      final drinks = payload['recorded_drinks'] as List;
      final sessions = payload['sessions'] as List;

      expect(foods, hasLength(1));
      expect((foods.first as Map)['name'], 'Banana');
      expect(drinks, hasLength(1));
      expect((drinks.first as Map)['ml'], 500);
      expect(sessions, hasLength(1));
      // Pre-workout predicted intensity reaches the engine within my component.
      expect((sessions.first as Map)['planned_intensity_1_10'], 8);
      expect(payload['environment_type'], isNotNull);
    },
  );
}
