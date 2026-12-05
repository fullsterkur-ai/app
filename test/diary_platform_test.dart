import 'package:app/services/diary_platform.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> reminder(String id, DateTime time) => {
    'id': id,
    'time': time.toUtc().toIso8601String(),
    'status': 'Pending',
    'text': 'Log a drink',
  };

  test(
    'muting or disabling alerts schedules nothing without changing records',
    () {
      final rows = [
        reminder('future', DateTime.now().add(const Duration(hours: 1))),
      ];
      for (final settings in [
        {'notifications': true, 'remindersMuted': true},
        {'notifications': false},
      ]) {
        expect(
          DiaryPlatform.scheduledReminders({...settings, 'reminders': rows}),
          isEmpty,
        );
        expect(rows.single['status'], 'Pending');
      }
    },
  );

  test('only future pending reminders are scheduled and snoozes get their own slot', () {
    final future = DateTime.now().add(const Duration(hours: 1));
    final pending = reminder('pending', future);
    final scheduled = DiaryPlatform.scheduledReminders({
      'notifications': true,
      'reminders': [
        pending,
        reminder('past', DateTime.now().subtract(const Duration(hours: 1))),
        {...reminder('skipped', future), 'status': 'Skipped'},
        {...reminder('bad-time', future), 'time': 'invalid'},
        {
          ...reminder('snoozed', future),
          'postponed': true,
          'scheduled': 'original-slot',
        },
      ],
    });
    expect(scheduled.map((e) => e['id']), ['pending', 'snoozed']);
    expect(scheduled.last['slot'], pending['time']);
  });
}
