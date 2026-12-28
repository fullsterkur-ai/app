import 'package:app/presentation/screens/diary/sleep.dart';
import 'package:app/presentation/screens/diary/widgets/sleep_face.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_root.dart';

/// Drives the real [SleepScreen] against a real [AthleteDiary] whose persist
/// and nutrition-plan callbacks are test doubles (no network). This exercises
/// the genuine recording, mood, delete, edit, persistence and plan-refresh
/// logic — nothing in the screen or diary is stubbed out.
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

  Future<void> pumpSleep(
    WidgetTester tester,
    AthleteDiary diary, {
    bool history = false,
  }) async {
    await tester.pumpWidget(
      appRoot(
        DiaryScope(
          diary: diary,
          child: SleepScreen(history: history),
        ),
      ),
    );
    await tester.pump();
  }

  // Unmount the screen so its 1-minute ticker is cancelled before the test ends.
  Future<void> dispose(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  Entry night(DateTime start, DateTime end) => {
    'id': 's1',
    'start': start.toUtc().toIso8601String(),
    'time': end.toUtc().toIso8601String(),
    'quality': 'Good',
    'mood': 'Okay',
  };

  testWidgets('records bedtime then wake, persisting each tap', (tester) async {
    final diary = makeDiary();
    await pumpSleep(tester, diary);

    expect(find.text('Sleep'), findsOneWidget);
    await tester.tap(find.text('Sleep'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(diary.data['bedtime'], isNotNull);

    expect(find.text("I'm Awake"), findsOneWidget);
    await tester.tap(find.text("I'm Awake"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(diary.data['wake'], isNotNull);

    expect(persisted.length, 2); // bedtime + wake, no plan refresh for either
    expect(planRefreshes, 0);
    await dispose(tester);
  });

  testWidgets('morning check-in logs a night with mood + quality, clears the '
      'timer, persists, and triggers the nutrition-plan refresh', (
    tester,
  ) async {
    final now = DateTime.now();
    final bed = now.subtract(const Duration(hours: 8));
    final diary = makeDiary({
      'bedtime': bed.toUtc().toIso8601String(),
      'wake': now.toUtc().toIso8601String(),
      'moods': {dayKey(now): 'Good'}, // pre-set so quality is all that's left
    });
    await pumpSleep(tester, diary);

    expect(find.text('How well did you sleep?'), findsOneWidget);
    await tester.tap(find.byType(SleepFace).last); // the face for "Great"
    await tester.pump();
    await tester.ensureVisible(find.text('Save Check-In'));
    await tester.pump();
    await tester.tap(find.text('Save Check-In'));
    await tester.pump();
    await tester.pump();

    final sleep = (diary.data['sleep'] as List).cast<Entry>();
    expect(sleep, hasLength(1));
    expect(sleep.single['quality'], 'Great');
    expect(diary.data['bedtime'], isNull);
    expect(diary.data['wake'], isNull);
    expect((diary.data['moods'] as Map)[dayKey(now)], 'Good');
    expect(persisted, isNotEmpty);
    expect(planRefreshes, 1); // sleep/moods change recalculates the plan
    await dispose(tester);
  });

  testWidgets('history shows a logged night and swipe-to-delete removes it', (
    tester,
  ) async {
    final now = DateTime.now();
    final diary = makeDiary({
      'sleep': [night(now.subtract(const Duration(hours: 8)), now)],
    });
    await pumpSleep(tester, diary, history: true);

    expect(find.byType(Dismissible), findsOneWidget);
    expect(find.textContaining('Good sleep, feeling okay'), findsOneWidget);
    expect(find.textContaining('·'), findsNothing);
    await tester.drag(find.byType(Dismissible), const Offset(-600, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect((diary.data['sleep'] as List), isEmpty);
    expect(persisted, isNotEmpty);
    await dispose(tester);
  });

  testWidgets('deleting a night works while the save is still running', (
    tester,
  ) async {
    final now = DateTime.now();
    final diary = AthleteDiary(
      // A real save takes a moment; the screen rebuilds in the meantime.
      (_) => Future<void>.delayed(const Duration(seconds: 2)),
      {
        'sleep': [night(now.subtract(const Duration(hours: 8)), now)],
      },
      (_) async => {'all_targets': <Entry>[]},
    );
    await pumpSleep(tester, diary, history: true);

    await tester.drag(find.byType(Dismissible), const Offset(-600, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(diary.entries('sleep'), isEmpty);
    expect(find.byType(Dismissible), findsNothing);
    await dispose(tester);
  });

  testWidgets('a night that could not be deleted comes back', (tester) async {
    final now = DateTime.now();
    final diary = AthleteDiary((_) async => throw StateError('offline'), {
      'sleep': [night(now.subtract(const Duration(hours: 8)), now)],
    }, (_) async => {'all_targets': <Entry>[]});
    await pumpSleep(tester, diary, history: true);

    await tester.drag(find.byType(Dismissible), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Could not save. Please try again.'), findsOneWidget);
    // Let the message close before looking at the row.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(diary.entries('sleep'), hasLength(1));
    expect(find.byType(ListTile).hitTestable(), findsOneWidget);
    await dispose(tester);
  });

  testWidgets('tapping a night opens the editor and saving re-persists it', (
    tester,
  ) async {
    final now = DateTime.now();
    final diary = makeDiary({
      'sleep': [night(now.subtract(const Duration(hours: 8)), now)],
    });
    await pumpSleep(tester, diary, history: true);

    await tester.tap(find.byType(ListTile));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Edit sleep'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump();

    final sleep = (diary.data['sleep'] as List).cast<Entry>();
    expect(sleep, hasLength(1));
    expect(sleep.single['id'], 's1');
    expect(persisted, isNotEmpty);
    expect(planRefreshes, 1); // editing sleep/mood recalculates the plan
    await dispose(tester);
  });
}
