import 'dart:async';

import 'package:app/presentation/screens/app/index.dart';
import 'package:app/presentation/screens/diary/nutrition.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:app/services/diary_platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DiaryPlatform.channel, (_) async => true);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DiaryPlatform.channel, null);
  });
  test('greeting uses the time and signed-in first name', () {
    expect(
      homeGreeting(DateTime(2026, 12, 5, 8), 'Rivinma Perera'),
      'Good morning, Rivinma',
    );
    expect(
      homeGreeting(DateTime(2026, 12, 5, 14), 'Rivinma'),
      'Good afternoon, Rivinma',
    );
    expect(homeGreeting(DateTime(2026, 12, 5, 19), null), 'Good evening');
  });

  for (final succeeds in [true, false]) {
    testWidgets(
      'swipe deletion safely handles delayed save: success=$succeeds',
      (tester) async {
        final pending = Completer<void>();
        final diary = AthleteDiary((_) => pending.future, {
          'foods': [
            {
              'id': 'meal',
              'name': 'Rice',
              'grams': 150,
              'time': DateTime.now().toUtc().toIso8601String(),
            },
          ],
        }, (_) async => {'all_targets': []});
        await tester.pumpWidget(
          MaterialApp(
            home: DiaryScope(
              diary: diary,
              child: const Scaffold(body: NutritionScreen(history: true)),
            ),
          ),
        );
        await tester.drag(find.byType(Dismissible), const Offset(-600, 0));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        expect(diary.entries('foods'), hasLength(1));
        if (succeeds) {
          pending.complete();
        } else {
          pending.completeError(StateError('Offline'));
        }
        await tester.pump();
        await tester.pumpAndSettle();
        expect(diary.entries('foods'), hasLength(succeeds ? 0 : 1));
        expect(
          find.byKey(const ValueKey('food-meal-Rice')),
          succeeds ? findsNothing : findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
