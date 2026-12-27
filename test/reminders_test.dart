import 'package:app/presentation/screens/diary/reminders.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/date_input.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:app/services/diary_platform.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_root.dart';

/// Verifies the dynamic reminder lifecycle: when the plan reports a nutrition
/// or hydration target as satisfied, its reminder is updated to Completed and
/// is no longer scheduled or shown as action-needed — i.e. meeting a
/// requirement automatically cancels its reminder. Nothing is stubbed inside
/// the diary; only the persist and plan callbacks are test doubles.
void main() {
  late List<Map<String, dynamic>> plan;

  AthleteDiary makeDiary([Entry? initial]) => AthleteDiary(
    (data) async {},
    initial ?? {},
    (payload) async => {'all_targets': plan},
  );

  Entry target(
    String id, {
    required String status,
    String nutrient = 'fluid',
    String label = 'Pre-workout fluid',
    num remaining = 300,
    String unit = 'ml',
  }) {
    final now = DateTime.now();
    return {
      'target_id': id,
      'status': status,
      'nutrient': nutrient,
      'label': label,
      'remaining_amount': remaining,
      'unit': unit,
      'window_start_utc': now
          .add(const Duration(hours: 1))
          .toUtc()
          .toIso8601String(),
      'window_end_utc': now
          .add(const Duration(hours: 3))
          .toUtc()
          .toIso8601String(),
    };
  }

  test(
    'a satisfied target cancels its reminder (Completed, unscheduled)',
    () async {
      plan = [target('t-fluid', status: 'active')];
      final diary = makeDiary({'notifications': true});

      // First reconciliation: the target is still active -> a Pending reminder
      // that is scheduled on the device.
      await diary.add('drinks', [
        {
          'id': 'd1',
          'ml': 100,
          'count': 1,
          'time': DateTime.now().toUtc().toIso8601String(),
        },
      ]);
      var reminder = diary
          .entries('reminders')
          .firstWhere((r) => r['id'] == 'target-t-fluid');
      expect(reminder['status'], 'Pending');
      expect(
        DiaryPlatform.scheduledReminders(diary.data).map((r) => r['id']),
        contains('target-t-fluid'),
      );

      // The athlete drinks enough; the plan now reports the target satisfied.
      plan = [target('t-fluid', status: 'completed')];
      await diary.add('drinks', [
        {
          'id': 'd2',
          'ml': 400,
          'count': 1,
          'time': DateTime.now().toUtc().toIso8601String(),
        },
      ]);

      reminder = diary
          .entries('reminders')
          .firstWhere((r) => r['id'] == 'target-t-fluid');
      expect(reminder['status'], 'Completed');
      // Auto-cancelled: no longer scheduled.
      expect(
        DiaryPlatform.scheduledReminders(diary.data).map((r) => r['id']),
        isNot(contains('target-t-fluid')),
      );
    },
  );

  test('a closed-window target expires instead of nagging', () async {
    plan = [target('t-carb', status: 'suppressed', nutrient: 'carbohydrates')];
    final diary = makeDiary({'notifications': true});

    await diary.add('foods', [
      {
        'id': 'f1',
        'name': 'Rice',
        'grams': 100.0,
        'time': DateTime.now().toUtc().toIso8601String(),
      },
    ]);

    final reminder = diary
        .entries('reminders')
        .firstWhere((r) => r['id'] == 'target-t-carb');
    expect(reminder['status'], 'Expired');
    expect(
      DiaryPlatform.scheduledReminders(diary.data).map((r) => r['id']),
      isNot(contains('target-t-carb')),
    );
  });

  testWidgets('Action Needed hides a completed reminder', (tester) async {
    plan = [];
    final diary = makeDiary({
      'notifications': true,
      'reminders': [
        {
          'id': 'r-pending',
          'text': 'Drink 300 ml water',
          'status': 'Pending',
          'time': DateTime.now()
              .add(const Duration(hours: 1))
              .toUtc()
              .toIso8601String(),
        },
        {
          'id': 'r-done',
          'text': 'Eat 30 g protein',
          'status': 'Completed',
          'time': DateTime.now()
              .add(const Duration(hours: 1))
              .toUtc()
              .toIso8601String(),
        },
      ],
    });

    await tester.pumpWidget(
      appRoot(DiaryScope(diary: diary, child: const Reminders())),
    );
    await tester.pump();

    expect(find.text('Drink 300 ml water'), findsOneWidget);
    expect(find.text('Eat 30 g protein'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('adding a reminder renders without a Material ancestor', (
    tester,
  ) async {
    plan = [];
    final diary = makeDiary({'notifications': true});

    await tester.pumpWidget(
      appRoot(DiaryScope(diary: diary, child: const Reminders())),
    );
    await tester.pump();

    await tester.tap(find.text('+ Add reminder'));
    await tester.pump();
    await tester.pump();

    // The category picker (Food / Hydration / Sleep) is choices() rendered
    // inside the same bottom sheet that hosts this screen's other pickers —
    // it has no Material ancestor, so a Material-only chip would throw here.
    expect(find.text('Add reminder'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Hydration'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('a reminder time that has passed today moves to tomorrow', () {
    final now = DateTime(2026, 12, 31, 18, 30);
    expect(
      nextOccurrence(DateTime(2026, 12, 31, 20), from: now),
      DateTime(2026, 12, 31, 20),
    );
    expect(
      nextOccurrence(DateTime(2026, 12, 31, 7, 15), from: now),
      DateTime(2027, 1, 1, 7, 15),
    );
    expect(
      nextOccurrence(DateTime(2026, 12, 31, 18, 30), from: now),
      DateTime(2027, 1, 1, 18, 30),
    );
  });

  testWidgets('a new reminder takes its time from DateInput', (tester) async {
    plan = [];
    final diary = makeDiary({'notifications': true});
    await tester.pumpWidget(
      appRoot(DiaryScope(diary: diary, child: const Reminders())),
    );
    await tester.pump();

    await tester.tap(find.text('+ Add reminder'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'Drink water');

    await tester.tap(find.byType(DateInput));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoDatePicker), findsOneWidget);
    await tester.tap(find.text('Select time'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoDatePicker), findsNothing);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final added = diary.entries('reminders').single;
    expect(added['text'], 'Drink water');
    final wait = entryTime(added).difference(DateTime.now()).inMinutes;
    expect(wait, inInclusiveRange(28, 30));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Later postpones with the same picker', (tester) async {
    plan = [];
    final diary = makeDiary({
      'notifications': true,
      'reminders': [
        {
          'id': 'r1',
          'kind': 'Hydration',
          'text': 'Drink 300 ml water',
          'status': 'Pending',
          'time': DateTime.now().toUtc().toIso8601String(),
        },
      ],
    });
    await tester.pumpWidget(
      appRoot(DiaryScope(diary: diary, child: const Reminders())),
    );
    await tester.pump();

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoDatePicker), findsOneWidget);
    await tester.tap(find.text('Select time'));
    await tester.pumpAndSettle();

    final moved = diary.entries('reminders').single;
    expect(moved['postponed'], true);
    final wait = entryTime(moved).difference(DateTime.now()).inMinutes;
    expect(wait, inInclusiveRange(13, 15));
    expect(tester.takeException(), isNull);
  });

  testWidgets('DateInput still writes a date as dd/mm/yyyy', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      appRoot(
        DateInput(
          inputProperties: InputProperties(controller: controller),
          mode: CupertinoDatePickerMode.date,
          maximumDate: DateTime(2020, 3, 5),
        ),
      ),
    );

    await tester.tap(find.byType(DateInput));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select date'));
    await tester.pumpAndSettle();

    expect(controller.text, '05/03/2020');
    expect(tester.takeException(), isNull);
  });
}
