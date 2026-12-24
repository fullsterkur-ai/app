import 'package:app/presentation/screens/diary/quick_bite_sheet.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:app/services/nutrition_plan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Exercises the intra-workout Quick Bite logging against the real
/// [AthleteDiary] and [openQuickBiteSheet] with test-double persist and
/// nutrition-plan callbacks (no network). Food and drink logging must persist
/// to the same diary keys the rest of the app reads and must trigger a plan
/// recalculation, since recovery/hydration targets depend on what was eaten.
void main() {
  late List<Entry> persisted;
  late int planRefreshes;

  AthleteDiary makeDiary([Entry? initial]) {
    persisted = [];
    planRefreshes = 0;
    return AthleteDiary(
      (data) async => persisted.add(Map<String, dynamic>.from(data)),
      initial ?? {},
      (payload) async {
        planRefreshes++;
        return {'all_targets': <Entry>[]};
      },
    );
  }

  Future<void> pumpSheetHost(WidgetTester tester, AthleteDiary diary) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DiaryScope(
          diary: diary,
          child: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => openQuickBiteSheet(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  test(
    'logging a food quick bite persists to foods and recalculates',
    () async {
      final diary = makeDiary();

      // Mirrors what the sheet writes for a "Banana" whole-portion pick.
      await diary.add('foods', [
        {
          'id': '1',
          'name': 'Banana',
          'grams': 120.0,
          'per100': {'carbs': 22.8, 'protein': 1.1, 'fat': 0.3},
          'time': DateTime.now().toUtc().toIso8601String(),
        },
      ]);

      expect(diary.today('foods').length, 1);
      expect(diary.today('foods').first['name'], 'Banana');
      expect(persisted, isNotEmpty);
      expect(planRefreshes, greaterThan(0));
    },
  );

  test('logging a drink quick bite adds fluid and recalculates', () async {
    final diary = makeDiary();
    final before = planRefreshes;

    // Mirrors what the sheet writes for a "Sports drink" pick.
    await diary.add('drinks', [
      {
        'id': '2',
        'ml': 500,
        'count': 1,
        'type': 'Sports drink',
        'time': DateTime.now().toUtc().toIso8601String(),
      },
    ]);

    expect(diary.fluidMl, 500);
    expect(planRefreshes, greaterThan(before));
  });

  testWidgets('the quick bite sheet opens and shows the food options', (
    tester,
  ) async {
    final diary = makeDiary();
    await pumpSheetHost(tester, diary);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('What are you eating?'), findsOneWidget);
    expect(find.text('Banana'), findsOneWidget);
    expect(find.text('Log it'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('logging from the sheet records the pick in the diary', (
    tester,
  ) async {
    final diary = makeDiary();
    await pumpSheetHost(tester, diary);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Banana is selected by default; log the whole portion.
    await tester.ensureVisible(find.text('Log it'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log it'));
    await tester.pumpAndSettle();

    expect(diary.today('foods'), isNotEmpty);
    expect(diary.today('foods').first['name'], 'Banana');
    expect(planRefreshes, greaterThan(0));

    // The macros have to survive into the plan request, not just the diary:
    // guidancePayload reads them from `per100`, so writing them anywhere else
    // logs the food and silently drops it from the recalculation.
    final logged = (guidancePayload(diary)['recorded_foods'] as List).first;
    expect(logged['name'], 'Banana');
    expect(logged['carbs_per_100g'], isNotNull);
    expect(logged['protein_per_100g'], isNotNull);
    expect(logged['fat_per_100g'], isNotNull);

    await tester.pumpWidget(const SizedBox());
  });
}
