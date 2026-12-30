import 'package:app/presentation/widgets/date_chart.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_root.dart';

void main() {
  final now = DateTime.now();
  final noon = DateTime(now.year, now.month, now.day, 12);
  DateTime daysAgo(int days) =>
      DateTime(noon.year, noon.month, noon.day - days, 12);

  Future<void> pumpChart(WidgetTester tester, List<DatedValue> values) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appRoot(
        ListView(
          children: [
            DateChart(values: values, unit: 'kg'),
            const SizedBox(height: 1000),
          ],
        ),
      ),
    );
  }

  LineChartData data(WidgetTester tester) =>
      tester.widget<LineChart>(find.byType(LineChart)).data;
  List<FlSpot> spots(WidgetTester tester) =>
      data(tester).lineBarsData.single.spots;

  testWidgets('a day has one point, the last value of that day', (
    tester,
  ) async {
    await pumpChart(tester, [
      (time: noon.add(const Duration(hours: 2)), value: 71),
      (time: noon, value: 75),
      (time: daysAgo(3), value: 70),
    ]);

    expect(spots(tester).map((s) => s.y), [70, 71]);
    expect(spots(tester).last.x - spots(tester).first.x, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the range decides how far back the chart goes', (tester) async {
    await pumpChart(tester, [
      (time: daysAgo(800), value: 80),
      (time: daysAgo(200), value: 76),
      (time: daysAgo(20), value: 72),
      (time: daysAgo(2), value: 70),
    ]);

    expect(spots(tester).map((s) => s.y), [72, 70]);
    for (final (label, count) in [('Week', 1), ('Year', 3), ('All', 4)]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(spots(tester), hasLength(count), reason: label);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('says so when the range has no values', (tester) async {
    await pumpChart(tester, [(time: daysAgo(100), value: 80)]);
    expect(find.text('Nothing logged in this time.'), findsOneWidget);
  });

  testWidgets('tapping a point keeps its value on screen', (tester) async {
    await pumpChart(tester, [(time: noon, value: 71.5)]);
    expect(data(tester).showingTooltipIndicators, isEmpty);

    // Today is always at the right edge, above the date labels.
    final chart = tester.getRect(find.byType(LineChart));
    await tester.tapAt(Offset(chart.right - 4, chart.center.dy));
    await tester.pumpAndSettle();

    final shown = data(tester).showingTooltipIndicators.single.showingSpots;
    final text = data(tester).lineTouchData.touchTooltipData
        .getTooltipItems(shown)
        .single!
        .text;
    expect(text, startsWith('71.5 kg\n'));
  });

  testWidgets('the page still scrolls when the drag starts on the chart', (
    tester,
  ) async {
    await pumpChart(tester, [(time: noon, value: 71.5)]);
    final before = tester.getTopLeft(find.byType(LineChart)).dy;
    await tester.drag(find.byType(LineChart), const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(LineChart)).dy, lessThan(before));
  });
}
