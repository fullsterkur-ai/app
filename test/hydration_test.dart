import 'package:app/presentation/screens/diary/hydration.dart';
import 'package:app/presentation/widgets/inputs/numeric_input.dart';
import 'package:flutter/cupertino.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Drives the real [HydrationScreen] and [AthleteDiary] with test-double
/// persist and nutrition-plan callbacks (no network). This exercises the real
/// water-logging, daily-intake and plan-refresh logic the hydration feature
/// depends on — nothing is stubbed inside the screen or the diary.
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

  Entry drink(int ml, {int count = 1, String type = 'Water', DateTime? at}) => {
    'id': 'd-$ml-${at?.millisecondsSinceEpoch ?? 0}',
    'ml': ml,
    'count': count,
    'type': type,
    'time': (at ?? DateTime.now()).toUtc().toIso8601String(),
  };

  Future<void> pumpHydration(WidgetTester tester, AthleteDiary diary) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DiaryScope(
          diary: diary,
          child: const Scaffold(body: HydrationScreen()),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> dispose(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  testWidgets('daily intake reflects the water actually logged today', (
    tester,
  ) async {
    final diary = makeDiary({
      'drinks': [drink(500, count: 2)],
    });

    expect(diary.fluidMl, 1000);

    await pumpHydration(tester, diary);
    expect(find.text('Today’s intake'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await dispose(tester);
  });

  testWidgets('a drink that could not be deleted stays in the history', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final diary = AthleteDiary((_) async => throw StateError('offline'), {
      'drinks': [drink(500)],
    }, (_) async => {'all_targets': <Entry>[]});
    await pumpHydration(tester, diary);

    await tester.drag(find.byType(Dismissible), const Offset(-900, 0));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(diary.entries('drinks'), hasLength(1));
    expect(find.byType(Dismissible), findsOneWidget);
    await dispose(tester);
  });

  testWidgets('deleting a drink works while the save is still running', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final diary = AthleteDiary(
      (_) => Future<void>.delayed(const Duration(seconds: 2)),
      {
        'drinks': [drink(500)],
      },
      (_) async => {'all_targets': <Entry>[]},
    );
    await pumpHydration(tester, diary);

    await tester.drag(find.byType(Dismissible), const Offset(-900, 0));
    await tester.pump(const Duration(milliseconds: 800));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(diary.entries('drinks'), isEmpty);
    expect(find.byType(Dismissible), findsNothing);
    await dispose(tester);
  });

  testWidgets('a custom amount is typed into the shared text input', (
    tester,
  ) async {
    final diary = makeDiary();

    await pumpHydration(tester, diary);
    await tester.tap(find.text('Custom ml'));
    await tester.pump();

    expect(find.byType(NumericInput), findsOneWidget);

    await tester.enterText(find.byType(CupertinoTextField), '350');
    await tester.pump();

    expect(find.textContaining('350 ml'), findsWidgets);
    expect(tester.takeException(), isNull);

    await dispose(tester);
  });

  test('logging water persists the drink and refreshes the plan', () async {
    final diary = makeDiary();

    await diary.add('drinks', [drink(750)]);

    expect(diary.entries('drinks').length, 1);
    expect(diary.fluidMl, 750);
    expect(persisted, isNotEmpty);
    expect(persisted.last['drinks'], isNotEmpty);
    expect(planRefreshes, greaterThan(0));
  });

  test('editing a drink updates intake and recalculates the plan', () async {
    final existing = drink(500);
    final diary = makeDiary({
      'drinks': [existing],
    });
    final before = planRefreshes;

    await diary.replace('drinks', existing, {...existing, 'count': 3});

    expect(diary.fluidMl, 1500);
    expect(planRefreshes, greaterThan(before));
  });

  test('deleting a drink lowers intake and recalculates the plan', () async {
    final existing = drink(500, count: 2);
    final diary = makeDiary({
      'drinks': [existing],
    });
    final before = planRefreshes;

    await diary.replace('drinks', existing, null);

    expect(diary.entries('drinks'), isEmpty);
    expect(diary.fluidMl, 0);
    expect(planRefreshes, greaterThan(before));
  });

  test('a drink logged on a previous day is not counted in today intake', () {
    final diary = makeDiary({
      'drinks': [
        drink(500, at: DateTime.now().subtract(const Duration(days: 1))),
        drink(600),
      ],
    });

    // Only today's 600 ml counts toward the daily progress.
    expect(diary.fluidMl, 600);
  });
}
