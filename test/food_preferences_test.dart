import 'package:app/presentation/screens/diary/food_preferences.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Drives the real [FoodPreferencesScreen] against a real [AthleteDiary] whose
/// persist and nutrition-plan callbacks are test doubles (no network). This
/// exercises the genuine load-from-diary and save behaviour — nothing in the
/// screen or diary is stubbed out.
void main() {
  late List<Entry> persisted;

  AthleteDiary makeDiary([Entry? initial]) {
    persisted = [];
    return AthleteDiary(
      (data) async => persisted.add(Map<String, dynamic>.from(data)),
      initial ?? {},
      (payload) async => {'all_targets': <Entry>[]},
    );
  }

  Future<void> pumpPrefs(WidgetTester tester, AthleteDiary diary) async {
    final router = GoRouter(
      initialLocation: '/prefs',
      routes: [
        GoRoute(
          path: '/prefs',
          builder: (context, state) =>
              DiaryScope(diary: diary, child: const FoodPreferencesScreen()),
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) =>
              const Scaffold(body: Text('settings-landing')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  testWidgets('prefills the fields from the diary', (tester) async {
    final diary = makeDiary({
      'diet': 'Vegetarian',
      'allergies': 'Peanuts',
      'dislikes': 'Olives',
    });
    await pumpPrefs(tester, diary);

    expect(find.text('Vegetarian'), findsOneWidget);
    expect(find.text('Peanuts'), findsOneWidget);
    expect(find.text('Olives'), findsOneWidget);
  });

  testWidgets('saves the three fields to the diary (trimmed)', (tester) async {
    final diary = makeDiary();
    await pumpPrefs(tester, diary);

    await tester.enterText(find.byType(TextField).at(0), '  Vegan  ');
    await tester.enterText(find.byType(TextField).at(1), 'Shellfish');
    await tester.enterText(find.byType(TextField).at(2), 'Cilantro');

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = persisted.firstWhere((e) => e.containsKey('diet'));
    expect(saved['diet'], 'Vegan');
    expect(saved['allergies'], 'Shellfish');
    expect(saved['dislikes'], 'Cilantro');
    // On save with no navigation stack, the screen returns to settings.
    expect(find.text('settings-landing'), findsOneWidget);
  });
}
