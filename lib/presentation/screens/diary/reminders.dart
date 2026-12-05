import 'package:app/presentation/widgets/buttons.dart';

import 'common.dart';
import 'hydration.dart';

/// Opens Notifications as a popup sheet (triggered from the header bell icon).
Future<void> openNotificationsPopup(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColor.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => FractionallySizedBox(
      heightFactor: 0.85,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
            child: Row(
              children: [
                const Icon(
                  Icons.notifications_rounded,
                  color: AppColor.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(child: title('Notifications')),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
          const Expanded(child: Reminders(inPopup: true)),
        ],
      ),
    ),
  );
}

class Reminders extends StatefulWidget {
  const Reminders({super.key, this.inPopup = false});
  final bool inPopup;

  @override
  State<Reminders> createState() => _RemindersState();
}

class _RemindersState extends State<Reminders> {
  int _tab = 0; // 0 = Action Needed, 1 = Upcoming Schedule

  @override
  Widget build(BuildContext c) {
    final diary = DiaryScope.of(c);
    final rows = [...diary.entries('reminders')]
      ..sort((a, b) => entryTime(a).compareTo(entryTime(b)));
    final now = DateTime.now();
    final pending = rows.where((e) {
      final end = DateTime.tryParse(e['windowEnd']?.toString() ?? '');
      return e['status'] == 'Pending' && (end == null || end.isAfter(now));
    }).toList();
    final actionNeeded = pending
        .where((e) => !entryTime(e).isAfter(now.add(const Duration(hours: 4))))
        .toList();
    final upcoming = pending
        .where((e) => entryTime(e).isAfter(now.add(const Duration(hours: 4))))
        .toList();
    final shown = _tab == 0 ? actionNeeded : upcoming;

    return DiaryPage(
      [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Mute reminders'),
          subtitle: hint('Keep reminders here without device alerts.'),
          value: diary.data['remindersMuted'] == true,
          onChanged: diary.saving
              ? null
              : (muted) =>
                    save(c, () => diary.change({'remindersMuted': muted})),
        ),
        // Action Needed | Upcoming Schedule
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColor.secondary,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              _tabPill('Action Needed', _tab == 0, () {
                setState(() => _tab = 0);
              }),
              _tabPill('Upcoming Schedule', _tab == 1, () {
                setState(() => _tab = 1);
              }),
            ],
          ),
        ),

        if (shown.isEmpty)
          Panel([
            hint(
              _tab == 0
                  ? 'No actions needed right now.'
                  : 'No upcoming reminders scheduled.',
            ),
          ]),

        for (final e in shown) _reminderCard(c, diary, e),

        if (_tab == 0 && upcoming.isNotEmpty) ...[
          title('Upcoming Schedule'),
          for (final e in upcoming.take(5))
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColor.secondary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                spacing: 10,
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    color: AppColor.fonts.secondary,
                    size: 18,
                  ),
                  Expanded(
                    child: Text(
                      '${stamp(c, entryTime(e))} — ${e['text']}',
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
      footer: Button(
        text: '+ Add reminder',
        onTap: () => addReminder(c, diary),
      ),
    );
  }

  Widget _tabPill(String label, bool active, VoidCallback onTap) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColor.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Rubik',
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: active ? Colors.white : AppColor.fonts.secondary,
          ),
        ),
      ),
    ),
  );

  Widget _reminderCard(BuildContext c, AthleteDiary diary, Entry e) {
    final isFood = e['kind'] == 'Food';
    final accent = isFood ? const Color(0xfff5a623) : AppColor.primary;
    final isPending = e['status'] == 'Pending';

    return Container(
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(14),
        border: Border(left: BorderSide(color: accent, width: 4)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          hint('Scheduled · ${stamp(c, entryTime(e))} · ${e['kind']}'),
          Text(
            e['text']?.toString() ?? '',
            style: const TextStyle(
              fontFamily: 'Rubik',
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (!isPending)
            hint(e['status']?.toString() ?? '')
          else
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    onPressed: diary.saving
                        ? null
                        : () => _takeReminder(c, diary, e),
                    child: Text(
                      isFood
                          ? 'Log food'
                          : e['kind'] == 'Sleep'
                          ? 'Log sleep'
                          : 'Log drink',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColor.fonts.info,
                      side: const BorderSide(
                        color: AppColor.primary,
                        width: 1.3,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    onPressed: diary.saving
                        ? null
                        : () => _postponeReminder(c, diary, e),
                    child: const Text(
                      'Later',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Skip',
                  icon: Icon(
                    Icons.close_rounded,
                    color: AppColor.fonts.secondary,
                    size: 18,
                  ),
                  onPressed: diary.saving
                      ? null
                      : () => save(
                          c,
                          () => diary.replace('reminders', e, {
                            ...e,
                            'status': 'Skipped',
                            'responseStatus': 'Skipped',
                            'respondedAt': DateTime.now()
                                .toUtc()
                                .toIso8601String(),
                            'responseScheduled': e['scheduled'] ?? e['time'],
                          }),
                        ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _takeReminder(
    BuildContext c,
    AthleteDiary diary,
    Entry e,
  ) async {
    final key = e['kind'] == 'Food'
        ? 'foods'
        : e['kind'] == 'Sleep'
        ? 'bedtime'
        : 'drinks';
    final before = diary.data[key];
    if (key == 'drinks') {
      await quickDrink(c);
    } else {
      await c.push(key == 'foods' ? '/app/add-food' : '/app/sleep');
    }
    if (c.mounted && before != diary.data[key]) {
      final current = diary
          .entries('reminders')
          .where((r) => r['id'] == e['id'])
          .firstOrNull;
      if (current != null) {
        await save(
          c,
          () => diary.replace('reminders', current, {
            ...current,
            if (e['requirement'] == null) 'status': 'Completed',
            'responseStatus': key == 'drinks'
                ? 'Drank it'
                : key == 'foods'
                ? 'Ate it'
                : 'Sleep now',
            'respondedAt': DateTime.now().toUtc().toIso8601String(),
            'responseScheduled': e['scheduled'] ?? e['time'],
          }),
        );
      }
    }
  }

  Future<void> _postponeReminder(
    BuildContext c,
    AthleteDiary diary,
    Entry e,
  ) async {
    final t = await pickTime(
      c,
      DateTime.now().add(const Duration(minutes: 15)),
      future: true,
    );
    if (t != null && c.mounted) {
      if (!t.isAfter(DateTime.now())) {
        message(c, 'Choose a future time.');
        return;
      }
      final end = DateTime.tryParse(e['windowEnd'] ?? '');
      if (end != null && !t.isBefore(end)) {
        message(c, "Choose a time within this reminder's window.");
        return;
      }
      await save(
        c,
        () => diary.replace('reminders', e, {
          ...e,
          'postponed': true,
          'responseStatus': 'Later',
          'respondedAt': DateTime.now().toUtc().toIso8601String(),
          'responseScheduled': e['scheduled'] ?? e['time'],
          'time': t.toUtc().toIso8601String(),
        }),
      );
    }
  }
}

Future<void> addReminder(BuildContext c, AthleteDiary diary) async {
  String kind = 'Food';
  String note = '';
  DateTime? time;
  final ok = await showDialog<bool>(
    context: c,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) => AlertDialog(
        title: const Text('Add reminder'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              hint('Category'),
              choices(
                ['Food', 'Hydration', 'Sleep'],
                kind,
                (s) => update(() => kind = s),
              ),
              TextField(
                onChanged: (s) => update(() => note = s.trim()),
                decoration: const InputDecoration(
                  labelText: 'Reminder message',
                  hintText: 'e.g., Drink 500 ml water before gym',
                ),
                maxLength: 120,
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.access_time_rounded, size: 18),
                onPressed: () async {
                  final t = await pickTime(
                    ctx,
                    time ?? DateTime.now().add(const Duration(minutes: 30)),
                    future: true,
                  );
                  if (t != null && ctx.mounted) update(() => time = t);
                },
                label: Text(time == null ? 'Choose time' : stamp(ctx, time!)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          action(
            'Save',
            note.isEmpty || time == null || !time!.isAfter(DateTime.now())
                ? null
                : () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    ),
  );
  if (ok == true && c.mounted) {
    await save(
      c,
      () => diary.add('reminders', [
        {
          'id': DateTime.now().microsecondsSinceEpoch.toString(),
          'kind': kind,
          'text': note,
          'status': 'Pending',
          'time': time!.toUtc().toIso8601String(),
        },
      ]),
    );
  }
}
