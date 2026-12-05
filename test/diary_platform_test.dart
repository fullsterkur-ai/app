import 'package:app/services/diary_platform.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DiaryPlatform.channel, (call) async {
          calls.add(call);
          return true;
        });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DiaryPlatform.channel, null);
  });

  Map<String, dynamic> reminder(String id, DateTime time) => {
    'id': id,
    'time': time.toUtc().toIso8601String(),
    'status': 'Pending',
    'text': 'Log a drink',
  };

  test('muting or disabling alerts cancels device schedules without changing records', () async {
    final rows = [
      reminder('future', DateTime.now().add(const Duration(hours: 1))),
    ];
    for (final settings in [
      {'notifications': true, 'remindersMuted': true},
      {'notifications': false},
    ]) {
      await DiaryPlatform.sync({...settings, 'reminders': rows});
      expect(calls.last.arguments['rows'], isEmpty);
      expect(rows.single['status'], 'Pending');
    }
  });

  test('only future pending reminders are scheduled and snoozes get their own slot', () async {
    final future = DateTime.now().add(const Duration(hours: 1));
    final pending = reminder('pending', future);
    await DiaryPlatform.sync({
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
    final scheduled = calls.single.arguments['rows'] as List;
    expect(scheduled.map((e) => e['id']), ['pending', 'snoozed']);
    expect(scheduled.last['slot'], pending['time']);
  });
}
