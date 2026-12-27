import 'package:app/presentation/screens/diary/hydration.dart';
import 'package:app/presentation/screens/diary/nutrition.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import 'package:app/presentation/widgets/container.dart';

import 'common.dart';

/// Everything the athlete has logged, one line per day. A day opens on tap, so
/// months of entries stay short, and only the rows on screen are built.
class FoodHistoryScreen extends StatefulWidget {
  const FoodHistoryScreen({super.key});

  @override
  State<FoodHistoryScreen> createState() => _FoodHistoryState();
}

class _FoodHistoryState extends State<FoodHistoryScreen> {
  /// The open day; null until the athlete picks one, '' when all are closed.
  String? _open;

  @override
  Widget build(BuildContext c) {
    final diary = DiaryScope.of(c);
    final all = [...diary.entries('foods'), ...diary.entries('drinks')]
      ..sort((a, b) => entryTime(b).compareTo(entryTime(a)));
    if (all.isEmpty) {
      return Center(child: hint('Nothing logged yet.'));
    }
    final days = <String, List<Entry>>{};
    for (final e in all) {
      (days[dayKey(entryTime(e))] ??= []).add(e);
    }
    final open = _open ?? days.keys.first;
    // A day is a String row and an entry is a Map row.
    final rows = <Object>[
      for (final day in days.keys) ...[day, if (day == open) ...days[day]!],
    ];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: rows.length,
          itemBuilder: (_, i) => switch (rows[i]) {
            final String day => _day(c, day, days[day]!, day == open),
            final row => _entry(c, diary, row as Entry),
          },
        ),
      ),
    );
  }

  String _dayName(BuildContext c, String day, DateTime time) {
    final now = DateTime.now();
    if (day == dayKey(now)) return 'Today';
    if (day == dayKey(DateTime(now.year, now.month, now.day - 1))) {
      return 'Yesterday';
    }
    return MaterialLocalizations.of(c).formatMediumDate(time);
  }

  Widget _day(BuildContext c, String day, List<Entry> rows, bool open) {
    final foods = rows.where((e) => e['ml'] == null).length;
    final ml = rows.fold<num>(
      0,
      (sum, e) => sum + ((e['ml'] as num?) ?? 0) * ((e['count'] as num?) ?? 1),
    );
    return Semantics(
      button: true,
      expanded: open,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _open = open ? '' : day),
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: AppContainer(
            child: Row(
              spacing: 10,
              children: [
                Expanded(
                  child: Text(
                    _dayName(c, day, entryTime(rows.first)),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                hint(
                  [
                    if (foods > 0) '$foods ${foods == 1 ? 'food' : 'foods'}',
                    if (ml > 0) '$ml ml',
                  ].join(', '),
                ),
                Icon(
                  open ? LucideIcons.chevron_up : LucideIcons.chevron_down,
                  size: 18,
                  color: AppColor.fonts.secondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Tap to change, swipe left to delete.
  Widget _entry(BuildContext c, AthleteDiary diary, Entry e) {
    final drink = e['ml'] != null;
    final amount = drink
        ? '${(e['ml'] as num) * ((e['count'] as num?) ?? 1)} ml'
        : '${(e['grams'] as num?)?.round() ?? 0} g';
    return Dismissible(
      key: ValueKey('${drink ? 'drink' : 'food'}-${e['id'] ?? e['time']}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: AppColor.danger,
        child: Icon(
          Icons.delete_outline,
          color: AppColor.fonts.primary,
          size: 20,
        ),
      ),
      // The row leaves with the saved diary, and slides back if saving fails.
      confirmDismiss: (_) async {
        await save(c, () => diary.replace(drink ? 'drinks' : 'foods', e, null));
        return false;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => drink ? quickDrink(c, edit: e) : editFood(c, diary, e),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            spacing: 12,
            children: [
              Icon(
                drink ? LucideIcons.glass_water : LucideIcons.utensils,
                size: 18,
                color: AppColor.primary,
              ),
              Expanded(
                child: Text(
                  '${e[drink ? 'type' : 'name'] ?? 'Drink'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              hint('$amount, ${clockText(c, entryTime(e))}'),
            ],
          ),
        ),
      ),
    );
  }
}
