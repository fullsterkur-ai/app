import 'package:app/presentation/screens/diary/nutrition.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'food picker starts empty and clearing a search cancels pending results',
    (tester) async {
      final diary = AthleteDiary((_) async {});
      await tester.pumpWidget(
        MaterialApp(
          home: DiaryScope(
            diary: diary,
            child: const Scaffold(body: FoodPicker()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Common foods'), findsNothing);
      expect(
        find.text(
          'Search for a food or choose a category to see matching foods.',
        ),
        findsOneWidget,
      );
      expect(find.byType(LinearProgressIndicator), findsNothing);

      final search = find.byType(TextField).first;
      await tester.enterText(search, 'rice');
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await tester.enterText(search, '');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('Matching foods'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
