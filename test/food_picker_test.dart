import 'package:app/presentation/screens/diary/food_picker.dart';
import 'package:app/presentation/screens/diary/widgets/selectable_tile.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_root.dart';

/// Regression guard for the "Choose food" screen.
///
/// This screen shipped to a device throwing "No Material widget found:
/// ActionChip widgets require a Material widget ancestor", because the app root
/// is [WidgetsApp.router] and the shortcut/category chips sat outside a
/// [Panel]. It had no test at all, so nothing caught it. Mounting it through
/// [appRoot] — the real root, with no Material ancestor — fails if a
/// Material-only widget is reintroduced here.
///
/// The food search itself is network-backed; it is allowed to fail here (the
/// screen catches it and shows a message). What is asserted is that the screen
/// builds and its food shortcuts and category filters render.
void main() {
  AthleteDiary makeDiary() => AthleteDiary(
    (data) async {},
    {},
    (payload) async => {'all_targets': <Entry>[]},
  );

  testWidgets('renders outside a Material ancestor, as the real app does', (
    tester,
  ) async {
    await tester.pumpWidget(
      appRoot(DiaryScope(diary: makeDiary(), child: const FoodPicker())),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Search food or meal'), findsOneWidget);
    // Food shortcuts and category filters, as shared tiles rather than chips.
    expect(find.text('Rice & Curry'), findsOneWidget);
    expect(find.text('Carbs'), findsOneWidget);
    expect(find.byType(SelectableTile), findsWidgets);

    // Let the debounced initial search run and fail closed, so the screen is
    // torn down without a pending timer.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('tapping a food shortcut fills the search field', (tester) async {
    await tester.pumpWidget(
      appRoot(DiaryScope(diary: makeDiary(), child: const FoodPicker())),
    );
    await tester.pump();

    await tester.tap(find.text('Oats & Banana'));
    await tester.pump();

    expect(find.text('Oats'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 300));
  });
}
