import 'package:app/presentation/screens/diary/food_history.dart';
import 'package:app/presentation/screens/diary/nutrition.dart';
import 'package:app/presentation/widgets/inputs/date_input.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_root.dart';

void main() {
  Entry meal(String id, Duration ago) => {
    'id': id,
    'name': 'Meal $id',
    'grams': 200,
    'time': DateTime.now().subtract(ago).toUtc().toIso8601String(),
  };

  Future<AthleteDiary> pump(WidgetTester tester, List<Entry> foods) async {
    final diary = AthleteDiary((_) async {}, {
      'foods': foods,
    }, (_) async => {'all_targets': <Entry>[]});
    await tester.pumpWidget(
      appRoot(DiaryScope(diary: diary, child: const FoodHistoryScreen())),
    );
    await tester.pump();
    return diary;
  }

  testWidgets('thousands of entries stay one short line per day', (
    tester,
  ) async {
    await pump(tester, [
      for (var i = 0; i < 2000; i++)
        meal('$i', Duration(days: i ~/ 20, seconds: i % 20)),
    ]);
    expect(find.text('Meal 0'), findsOneWidget);
    // Yesterday is closed until it is tapped, and rows off screen are not built.
    expect(find.text('Meal 21'), findsNothing);
    expect(find.textContaining('Meal').evaluate().length, lessThan(30));

    await tester.tap(find.text('Today'));
    await tester.pump();
    expect(find.text('Meal 0'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('swiping an entry deletes it', (tester) async {
    final diary = await pump(tester, [
      meal('a', Duration.zero),
      meal('b', Duration.zero),
    ]);
    await tester.drag(find.text('Meal a'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(diary.entries('foods').map((e) => e['id']), ['b']);
    expect(find.text('Meal a'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping an entry edits it and keeps its time', (tester) async {
    final diary = await pump(tester, [meal('a', const Duration(minutes: 1))]);
    final before = entryTime(diary.entries('foods').single);

    await tester.tap(find.text('Meal a'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, '350');
    await tester.tap(find.byType(DateInput));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoDatePicker), findsOneWidget);
    await tester.tap(find.text('Select time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = diary.entries('foods').single;
    expect(saved['grams'], 350);
    expect(entryTime(saved).difference(before).inMinutes, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed delete keeps the entry on screen', (tester) async {
    final diary = AthleteDiary((_) async => throw Exception('offline'), {
      'foods': [meal('a', Duration.zero)],
    }, (_) async => {'all_targets': <Entry>[]});
    await tester.pumpWidget(
      appRoot(DiaryScope(diary: diary, child: const FoodHistoryScreen())),
    );
    await tester.pump();

    await tester.drag(find.text('Meal a'), const Offset(-500, 0));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Meal a'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });

  test('an edited time stays on the day of the entry', () {
    expect(
      onDayOf(DateTime(2026, 12, 25, 8), DateTime(2026, 12, 27, 19, 45)),
      DateTime(2026, 12, 25, 19, 45),
    );
  });
}
