import 'package:app/presentation/screens/diary/nutrition_preferences.dart';
import 'package:app/presentation/widgets/toggle.dart';
import 'package:app/presentation/screens/diary/widgets/toggle_row.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_root.dart';

/// Drives the real [NutritionPreferencesScreen] against a real [AthleteDiary]
/// whose persist callback is a test double (no network). Confirms the research
/// consent and full-day switches read from, and write to, the diary with the
/// exact fields the research export relies on.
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

  Future<void> pump(WidgetTester tester, AthleteDiary diary) async {
    await tester.pumpWidget(
      appRoot(
        DiaryScope(diary: diary, child: const NutritionPreferencesScreen()),
      ),
    );
    await tester.pump();
  }

  testWidgets('reflects existing consent state from the diary', (tester) async {
    await pump(tester, makeDiary({'researchConsent': true}));
    final research = tester.widget<ToggleRow>(find.byType(ToggleRow).first);
    expect(research.value, isTrue);
  });

  testWidgets('granting research consent writes the audit fields', (
    tester,
  ) async {
    final diary = makeDiary();
    await pump(tester, diary);

    await tester.tap(find.byType(AppToggle).first);
    await tester.pumpAndSettle();

    final saved = persisted.single;
    expect(saved['researchConsent'], isTrue);
    expect(saved['consentVersion'], 'c4-diary-export-v1');
    expect(saved['consentUpdatedAt'], isA<String>());
  });

  testWidgets('full-day toggle persists the flag', (tester) async {
    final diary = makeDiary();
    await pump(tester, diary);

    await tester.tap(find.byType(AppToggle).last);
    await tester.pumpAndSettle();

    expect(persisted.first['fullDay'], isTrue);
  });

  testWidgets('full-day toggle asks for a fresh plan', (tester) async {
    final diary = makeDiary();
    await pump(tester, diary);

    await tester.tap(find.byType(AppToggle).last);
    await tester.pumpAndSettle();

    // The switch feeds `full_day_nutrition` to the backend, so flipping it has
    // to ask for a new plan rather than wait for an unrelated field to change.
    expect(persisted.first['planRefreshPending'], isTrue);
    expect(diary.data['planRefreshPending'], isNot(true));
  });

  testWidgets('withdrawing research consent still stamps the audit fields', (
    tester,
  ) async {
    final diary = makeDiary({
      'researchConsent': true,
      'consentVersion': 'c4-diary-export-v1',
      'consentUpdatedAt': '2026-01-01T00:00:00.000Z',
    });
    await pump(tester, diary);

    await tester.tap(find.byType(AppToggle).first);
    await tester.pumpAndSettle();

    final saved = persisted.single;
    expect(saved['researchConsent'], isFalse);
    expect(saved['consentVersion'], 'c4-diary-export-v1');
    expect(saved['consentUpdatedAt'], isNot('2026-01-01T00:00:00.000Z'));
  });
}
