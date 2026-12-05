import 'package:app/services/athlete_diary.dart';
import 'package:app/presentation/screens/diary/hydration.dart';
import 'package:app/presentation/screens/diary/nutrition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Entry target(double remaining) => {
  'target_id': 'verified-target',
  'nutrient': 'protein',
  'label': 'Recovery protein',
  'remaining_amount': remaining,
  'unit': 'g',
  'window_start_utc': '2030-01-01T10:00:00Z',
  'status': remaining == 0 ? 'completed' : 'pending',
};

void main() {
  test('a failed plan refresh preserves confirmed intake', () async {
    Entry? stored;
    final diary = AthleteDiary(
      (value) async {
        stored = value;
      },
      {
        'reminders': [
          {
            'id': 'prior-target',
            'backendTarget': true,
            'status': 'Pending',
            'time': '2030-01-01T10:00:00Z',
          },
        ],
      },
      (_) async => throw StateError('Unavailable'),
    );
    await diary.add('foods', [
      {
        'id': 'fixture',
        'name': 'Test food',
        'grams': 100,
        'time': DateTime.now().toUtc().toIso8601String(),
      },
    ]);
    expect(stored!['foods'].length, 1);
    expect(diary.entries('foods').length, 1);
    expect(diary.data['planRefreshFailed'], isTrue);
    expect(diary.data['planRefreshPending'], isTrue);
    expect(diary.entries('reminders').single['status'], 'Paused');
    expect(diary.saving, isFalse);
  });

  test(
    'confirmed consumption and corrections use returned backend targets',
    () async {
      final remaining = [20.0, 0.0, 20.0];
      final diary = AthleteDiary(
        (_) async {},
        null,
        (_) async => {
          'all_targets': [target(remaining.removeAt(0))],
        },
      );
      await diary.updateWorkoutSchedule([]);
      final food = {
        'id': 'fixture',
        'name': 'Test food',
        'grams': 100,
        'time': DateTime.now().toUtc().toIso8601String(),
      };
      await diary.add('foods', [food]);
      expect(diary.entries('reminders').single['status'], 'Completed');
      await diary.replace('foods', food, null);
      expect(diary.entries('reminders').single['status'], 'Pending');
      expect(
        diary.data['backendPlan']['all_targets'].single['remaining_amount'],
        20,
      );
      expect(portionGrams(20, 40), 50);
      expect(portionGrams(20, null), isNull);
    },
  );

  test('recalculation preserves skipped and postponed reminders', () async {
    final diary = AthleteDiary(
      (_) async {},
      null,
      (_) async => {
        'all_targets': [target(20)],
      },
    );
    await diary.updateWorkoutSchedule([]);
    final reminder = diary.entries('reminders').single;
    await diary.replace('reminders', reminder, {
      ...reminder,
      'status': 'Skipped',
    });
    await diary.change({'gym': 'Indoor AC'});
    expect(diary.entries('reminders').single['status'], 'Skipped');
    final skipped = diary.entries('reminders').single;
    await diary.replace('reminders', skipped, {
      ...skipped,
      'status': 'Pending',
      'postponed': true,
      'time': '2030-01-01T10:30:00Z',
    });
    await diary.change({'gym': 'Outdoor'});
    expect(diary.entries('reminders').single['time'], '2030-01-01T10:30:00Z');
    expect(diary.entries('foods'), isEmpty);
    expect(diary.entries('drinks'), isEmpty);
  });

  testWidgets(
    'bottle selection requires confirmation and saves two 500 ml bottles',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final diary = AthleteDiary(
        (_) async {},
        null,
        (_) async => {'all_targets': []},
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DiaryScope(diary: diary, child: const HydrationScreen()),
          ),
        ),
      );
      await tester.tap(find.byTooltip('Add 500 ml bottle'));
      await tester.pump();
      expect(diary.entries('drinks'), isEmpty);
      await tester.tap(find.byTooltip('Add 500 ml bottle'));
      await tester.pump();
      await tester.tap(find.text('I drank this · 1 L'));
      await tester.pumpAndSettle();
      expect(diary.fluidMl, 1000);
      expect(diary.entries('drinks').single['count'], 2);
      expect(
        tester
            .widgetList<Bottle>(find.byType(Bottle))
            .where((b) => b.small && b.ml == 500)
            .length,
        2,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
