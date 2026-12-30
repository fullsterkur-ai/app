import 'package:app/presentation/screens/app/home/widgets/weight_card.dart';
import 'package:app/presentation/screens/app/index.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'app_root.dart';

void main() {
  /// What the server holds. Every opened diary is a separate copy of it, the
  /// same as in the app.
  late Entry stored;
  late List<Entry> planRequests;

  setUp(() {
    stored = {};
    planRequests = [];
  });

  Future<AthleteDiary> openDiary() async => AthleteDiary(
    (data) async => stored = {...data},
    {...stored},
    (payload) async {
      planRequests.add(payload);
      return {'all_targets': <Entry>[]};
    },
  );

  Future<void> pumpHome(
    WidgetTester tester, {
    Future<AthleteDiary> Function()? open,
    Future<Map<String, dynamic>> Function()? programme,
    Size size = const Size(360, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/app',
      routes: [
        GoRoute(
          path: '/app',
          builder: (_, _) => HomeScreen(
            openDiary: open ?? openDiary,
            fetchProgramme: programme ?? () async => throw Exception('none'),
          ),
          routes: [
            for (final page in [
              'train',
              'sleep',
              'hydration',
              'nutrition',
              'add-food',
              'notifications',
            ])
              GoRoute(path: page, builder: (_, _) => Text('page $page')),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(appRouterRoot(router));
    await tester.pumpAndSettle();
  }

  String now() => DateTime.now().toUtc().toIso8601String();

  Entry sampleDay() {
    final woke = DateTime.now().subtract(const Duration(minutes: 5)).toUtc();
    return {
      'sleep': [
        {
          'id': 's1',
          'start': woke
              .subtract(const Duration(hours: 7, minutes: 30))
              .toIso8601String(),
          'time': woke.toIso8601String(),
          'quality': 'Fair',
          'mood': 'Okay',
        },
      ],
      'foods': [
        for (final id in ['1', '2', '3']) {'id': id, 'time': now()},
      ],
      'drinks': [
        {'id': 'd', 'ml': 500, 'count': 3, 'time': now()},
      ],
      'bodyWeightKg': 70.0,
      'weightHistory': [
        {'kg': 71.5, 'time': now()},
        {'kg': 70.0, 'time': now()},
      ],
    };
  }

  testWidgets('shows what was logged today', (tester) async {
    stored = sampleDay();
    await pumpHome(
      tester,
      programme: () async => {
        'program': {'name': 'PPL training'},
        'current_week': 4,
        'next_session': {'day': 2},
      },
    );

    expect(find.text('7.5 hours'), findsOneWidget);
    expect(find.text('Fair quality'), findsOneWidget);
    expect(find.text('3 foods logged'), findsOneWidget);
    expect(find.text('1.5 L drank'), findsOneWidget);
    expect(find.text('70 kg'), findsOneWidget);
    expect(find.byType(WeightChart), findsOneWidget);
    expect(find.text('PPL training'), findsOneWidget);
    expect(find.text('Week 4, day 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new athlete sees empty cards', (tester) async {
    await pumpHome(tester, size: const Size(320, 900));

    expect(find.text('No active program'), findsOneWidget);
    expect(find.text('Not logged yet'), findsOneWidget);
    expect(find.text('Nothing logged yet'), findsOneWidget);
    expect(find.byType(WeightChart), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saving a weight asks for a new plan and keeps food logged '
      'elsewhere', (tester) async {
    await pumpHome(tester);
    // Logged on another screen while Home was open.
    stored = {
      'foods': [
        {'id': 'f', 'name': 'Rice', 'time': now()},
      ],
    };

    await tester.tap(find.text('Log weight'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), '72.5');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(stored['bodyWeightKg'], 72.5);
    expect(stored['foods'], hasLength(1));
    expect(planRequests.single['body_weight_kg'], 72.5);
    expect(find.textContaining('72.5 kg'), findsOneWidget);
    expect(find.text('1 food logged'), findsOneWidget);
  });

  testWidgets('saves the mood as the same words the sleep check-in uses', (
    tester,
  ) async {
    await pumpHome(tester);
    // Logged on another screen while Home was open.
    stored = {
      'foods': [
        {'id': 'f', 'name': 'Rice', 'time': now()},
      ],
    };
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();

    expect((stored['moods'] as Map).values.single, 'Great');
    expect(stored['foods'], hasLength(1));
    expect(planRequests.single['mood_1_5'], 5.0);
  });

  testWidgets('reads the diary again after another screen closes', (
    tester,
  ) async {
    await pumpHome(tester);
    await tester.tap(find.text('Log a drink'));
    await tester.pumpAndSettle();
    expect(find.text('page hydration'), findsOneWidget);

    stored = {
      'drinks': [
        {'id': 'd', 'ml': 750, 'count': 1, 'time': now()},
      ],
    };
    tester.element(find.text('page hydration')).pop();
    await tester.pumpAndSettle();
    expect(find.text('750 ml drank'), findsOneWidget);
  });

  testWidgets('training stays usable when the diary cannot load', (
    tester,
  ) async {
    var fail = true;
    await pumpHome(
      tester,
      open: () async => fail ? throw StateError('offline') : openDiary(),
    );
    expect(find.text('Could not load your diary.'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Log a drink'), findsOneWidget);

    await tester.tap(find.text('Start training'));
    await tester.pumpAndSettle();
    expect(find.text('page train'), findsOneWidget);
  });
}
