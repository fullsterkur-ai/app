import 'dart:math';

import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/pill.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' show MaterialLocalizations;
import 'package:flutter/widgets.dart';

typedef DatedValue = ({DateTime time, double value});

enum DateChartRange {
  week('Week', 6),
  month('Month', 30),
  year('Year', 366),
  all('All', null);

  const DateChartRange(this.label, this.days);

  final String label;

  /// Days before today, or null to start at the first value.
  final int? days;
}

/// A line chart with the date on the x axis. A day has one point, the last
/// value of that day. Tapping a point shows its value and date.
class DateChart extends StatefulWidget {
  const DateChart({
    super.key,
    required this.values,
    required this.unit,
    this.initialRange = DateChartRange.month,
  });

  final List<DatedValue> values;
  final String unit;
  final DateChartRange initialRange;

  @override
  State<DateChart> createState() => _DateChartState();
}

class _DateChartState extends State<DateChart> {
  late DateChartRange _range = widget.initialRange;
  double? _selectedDay;

  // Counted in UTC so a clock change cannot make a day shorter or longer.
  static int _dayNumber(DateTime time) {
    final local = time.toLocal();
    return DateTime.utc(
      local.year,
      local.month,
      local.day,
    ).difference(DateTime.utc(1970)).inDays;
  }

  static DateTime _date(double day) =>
      DateTime.utc(1970).add(Duration(days: day.round()));

  static String _number(double value) =>
      value.toStringAsFixed(value % 1 == 0 ? 0 : 1);

  @override
  Widget build(BuildContext context) {
    final byDay = <int, double>{
      for (final item in [
        ...widget.values,
      ]..sort((a, b) => a.time.compareTo(b.time)))
        _dayNumber(item.time): item.value,
    };
    final today = _dayNumber(DateTime.now());
    final oldest = byDay.keys.fold(today, min);
    // A multiple of 3, so the 4 date labels fall on whole days.
    final span = _range.days ?? max(6, ((today - oldest) / 3).ceil() * 3);
    final first = today - span;
    final spots = [
      for (final MapEntry(key: day, :value) in byDay.entries)
        if (day >= first && day <= today) FlSpot(day.toDouble(), value),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final range in DateChartRange.values)
                  Pill(
                    active: range == _range,
                    onTap: () => setState(() {
                      _range = range;
                      _selectedDay = null;
                    }),
                    child: Text(range.label),
                  ),
              ],
            ),
            SizedBox(
              height: 180,
              child: spots.isEmpty
                  ? Center(
                      child: Text(
                        'Nothing logged in this time.',
                        style: TextStyle(color: AppColor.fonts.secondary),
                      ),
                    )
                  : Semantics(
                      label:
                          'From ${_number(spots.first.y)} to '
                          '${_number(spots.last.y)} ${widget.unit}',
                      child: _chart(context, spots, first, today),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chart(
    BuildContext context,
    List<FlSpot> spots,
    int first,
    int today,
  ) {
    final dates = MaterialLocalizations.of(context);
    final labelStyle = TextStyle(color: AppColor.fonts.secondary);
    final values = [for (final spot in spots) spot.y];
    final low = values.reduce(min).floor();
    final step = max(1, ((values.reduce(max) - low) / 2).ceil());
    final grid = BorderSide(color: AppColor.fonts.secondary, width: 0.5);
    final line = LineChartBarData(
      spots: spots,
      color: AppColor.primary,
      dotData: FlDotData(
        // A year of points would hide the line.
        show: spots.length <= 31,
        getDotPainter: (_, _, _, _) =>
            FlDotCirclePainter(radius: 4, color: AppColor.primary),
      ),
    );
    final selected = spots.where((spot) => spot.x == _selectedDay).firstOrNull;

    return LineChart(
      duration: Duration.zero,
      LineChartData(
        minX: first.toDouble(),
        maxX: today.toDouble(),
        baselineX: first.toDouble(),
        minY: low.toDouble(),
        maxY: (low + step * 2).toDouble(),
        baselineY: low.toDouble(),
        borderData: FlBorderData(
          border: Border(top: grid, bottom: grid),
        ),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: step.toDouble(),
          getDrawingHorizontalLine: (_) =>
              FlLine(color: grid.color, strokeWidth: grid.width),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: step.toDouble(),
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text(_number(value), style: labelStyle),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: (today - first) / 3,
              getTitlesWidget: (value, meta) {
                final date = _date(value);
                return SideTitleWidget(
                  meta: meta,
                  fitInside: SideTitleFitInsideData.fromTitleMeta(
                    meta,
                    distanceFromEdge: 0,
                  ),
                  child: Text(
                    today - first > 366
                        ? '${date.month}/${date.year}'
                        : dates.formatShortMonthDay(date),
                    style: labelStyle,
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [line],
        showingTooltipIndicators: [
          if (selected != null)
            ShowingTooltipIndicators([LineBarSpot(line, 0, selected)]),
        ],
        lineTouchData: LineTouchData(
          // The built in tooltip closes when the finger is lifted.
          handleBuiltInTouches: false,
          touchSpotThreshold: 24,
          touchCallback: (event, response) {
            if (event is! FlTapUpEvent) return;
            setState(
              () => _selectedDay = response?.lineBarSpots?.firstOrNull?.x,
            );
          },
          touchTooltipData: LineTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipColor: (_) => AppColor.secondary,
            getTooltipItems: (touched) => [
              for (final spot in touched)
                LineTooltipItem(
                  '${_number(spot.y)} ${widget.unit}\n'
                  '${dates.formatShortDate(_date(spot.x))}',
                  TextStyle(
                    color: AppColor.fonts.primary,
                    fontSize: AppFont.normal,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
