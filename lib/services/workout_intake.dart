import 'dart:math' as math;

/// Input boundary for a signed-in workout provider. Only pass requirements
/// approved for this athlete and session, including their allocation window.
class WorkoutIntake {
  const WorkoutIntake(this.sessions);
  final List<Map<String, dynamic>> sessions;
  static const nutrients = {
    'carbs': 'Carbohydrate',
    'protein': 'Protein',
    'fluid': 'Fluid',
    'fat': 'Fat',
  };
  static String unit(String nutrient) => nutrient == 'fluid' ? 'ml' : 'g';

  List<Map<String, dynamic>> timeline(
    List<Map<String, dynamic>> foods,
    List<Map<String, dynamic>> drinks,
  ) {
    final windows = <Map<String, dynamic>>[];
    for (final session in sessions) {
      for (final target
          in (session['requirements'] as List? ?? [])
              .cast<Map<String, dynamic>>()) {
        final n = target['amount'];
        if (!nutrients.containsKey(target['nutrient']) ||
            n is! num ||
            !n.isFinite ||
            n <= 0)
          continue;
        windows.add({
          ...target,
          'session': session['id'],
          'remaining': n.toDouble(),
        });
      }
    }
    windows.sort(
      (a, b) => DateTime.parse(a['end']).compareTo(DateTime.parse(b['end'])),
    );
    final entries = [...foods, ...drinks]
      ..sort(
        (a, b) =>
            DateTime.parse(a['time']).compareTo(DateTime.parse(b['time'])),
      );
    for (final entry in entries) {
      final at = DateTime.parse(entry['time']);
      final amounts = <String, double>{};
      if (entry['ml'] != null) {
        amounts['fluid'] =
            (entry['ml'] as int) * (entry['count'] as int).toDouble();
      } else {
        for (final key in ['carbs', 'protein', 'fat']) {
          final density = entry['per100']?[key];
          if (density is num && density.isFinite && density > 0)
            amounts[key] = (entry['grams'] as num) * density / 100;
        }
      }
      for (final w in windows) {
        final key = w['nutrient'] as String;
        if (at.isBefore(DateTime.parse(w['start'])) ||
            !at.isBefore(DateTime.parse(w['end'])))
          continue;
        if (key == 'fluid' &&
            w['drinkType'] != null &&
            entry['type'] != w['drinkType'])
          continue;
        final available = amounts[key] ?? 0;
        final use = math.min(available, w['remaining'] as double);
        amounts[key] = available - use;
        w['remaining'] = (w['remaining'] as double) - use;
      }
    }
    return windows;
  }
}
