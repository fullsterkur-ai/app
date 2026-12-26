import 'package:app/core/constants/theme/fonts.dart';

import 'dart:convert';

import 'package:app/presentation/screens/diary/widgets/selectable_tile.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/date_input.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/cupertino.dart' show CupertinoDatePickerMode;

import 'common.dart';
import 'hydration.dart';

/// The next time the clock shows [picked]'s hour and minute: later today, or
/// tomorrow when that time has already passed.
DateTime nextOccurrence(DateTime picked, {DateTime? from}) {
  final now = from ?? DateTime.now();
  final today = DateTime(
    now.year,
    now.month,
    now.day,
    picked.hour,
    picked.minute,
  );
  return today.isAfter(now)
      ? today
      : DateTime(now.year, now.month, now.day + 1, picked.hour, picked.minute);
}

/// Opens Notifications as a popup sheet (triggered from the header bell icon).
Future<void> openNotificationsPopup(BuildContext context) {
  return showAppBottomSheet<void>(
    context,
    child: Builder(
      builder: (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * .8,
        child: Column(
          children: [
            Row(
              spacing: 8,
              children: [
                const Icon(
                  Icons.notifications_rounded,
                  color: AppColor.primary,
                  size: 22,
                ),
                Expanded(child: title('Notifications')),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.pop(ctx),
                  child: Icon(
                    Icons.close_rounded,
                    color: AppColor.fonts.secondary,
                  ),
                ),
              ],
            ),
            const Expanded(child: Reminders(inPopup: true)),
          ],
        ),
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
    final pending = rows.where((e) => e['status'] == 'Pending').toList();
    final now = DateTime.now();
    final actionNeeded = pending
        .where((e) => !entryTime(e).isAfter(now.add(const Duration(hours: 4))))
        .toList();
    final upcoming = pending
        .where((e) => entryTime(e).isAfter(now.add(const Duration(hours: 4))))
        .toList();
    // Each tab shows its own slice and nothing else. Falling back to the wider
    // list put finished reminders under "Upcoming Schedule", and repeated the
    // upcoming ones under "Action Needed" where the strip below already lists
    // them. An empty slice is what the empty state is for.
    final shown = _tab == 0 ? actionNeeded : upcoming;

    return DiaryPage(
      [
        // Image 12 segmented toggle: Action Needed | Upcoming Schedule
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
                      style: const TextStyle(fontSize: AppFont.normal),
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
    child: SelectableTile(
      label: label,
      selected: active,
      pill: true,
      background: Colors.transparent,
      padding: const EdgeInsets.symmetric(vertical: 9),
      onTap: onTap,
    ),
  );

  Widget _reminderCard(BuildContext c, AthleteDiary diary, Entry e) {
    final isFood = e['kind'] == 'Food';
    final accent = isFood ? AppColor.warning : AppColor.primary;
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
          hint('${e['kind']}, ${stamp(c, entryTime(e))}'),
          Text(
            e['text']?.toString() ?? '',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (!isPending)
            hint(e['status']?.toString() ?? '')
          else
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Button(
                    text: 'Take It Now',
                    disabled: diary.saving,
                    onTap: () => _takeReminder(c, diary, e),
                  ),
                ),
                Expanded(
                  child: Button(
                    text: 'Later',
                    variant: ButtonVariant.secondary,
                    disabled: diary.saving,
                    onTap: () => _postponeReminder(c, diary, e),
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: diary.saving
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
                  child: Tooltip(
                    message: 'Skip',
                    child: Icon(
                      Icons.close_rounded,
                      color: AppColor.fonts.secondary,
                      size: 18,
                    ),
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
    final kind = e['kind'];
    // Sleep is watched across every field the sleep screen can write: it
    // records waking as `wake`, and acting on a bedtime reminder by logging
    // the night that follows is the common case, so watching `bedtime` alone
    // left the reminder pending after the athlete had already answered it.
    final keys = kind == 'Food'
        ? const ['foods']
        : kind == 'Sleep'
        ? const ['bedtime', 'wake', 'sleep']
        : const ['drinks'];
    final before = {for (final k in keys) k: jsonEncode(diary.data[k])};
    if (kind == 'Food') {
      await c.push('/app/add-food');
    } else if (kind == 'Sleep') {
      await c.push('/app/sleep');
    } else {
      await quickDrink(c);
    }
    final changed =
        c.mounted && keys.any((k) => before[k] != jsonEncode(diary.data[k]));
    if (changed) {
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
            'responseStatus': kind == 'Food'
                ? 'Ate it'
                : kind == 'Sleep'
                ? 'Sleep now'
                : 'Drank it',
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
    final picked = await showDateInputPicker(
      c,
      mode: CupertinoDatePickerMode.time,
      initialDate: DateTime.now().add(const Duration(minutes: 15)),
    );
    if (picked != null && c.mounted) {
      final t = nextOccurrence(picked);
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
  final noteCtrl = TextEditingController();
  final timeCtrl = TextEditingController();
  final ok = await showAppBottomSheet<bool>(
    c,
    child: StatefulBuilder(
      builder: (ctx, update) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              title('Add reminder'),
              hint('Category'),
              choices(
                ['Food', 'Hydration', 'Sleep'],
                kind,
                (s) => update(() => kind = s),
              ),
              TextInput(
                inputProperties: InputProperties(
                  label: 'Reminder message',
                  placeholder: 'e.g., Drink 500 ml water before gym',
                  controller: noteCtrl,
                  maxLength: 120,
                ),
                inputFormatters: [Input.lengthLimitingTextInputFormatter(120)],
              ),
              DateInput(
                inputProperties: InputProperties(
                  label: 'Time',
                  placeholder: 'Choose time',
                  controller: timeCtrl,
                ),
                mode: CupertinoDatePickerMode.time,
                initialDate: DateTime.now().add(const Duration(minutes: 30)),
                format: (picked) => stamp(ctx, nextOccurrence(picked)),
                onChanged: (picked) => time = nextOccurrence(picked),
              ),
              Button(
                text: 'Save',
                onTap: () {
                  note = noteCtrl.text.trim();
                  if (note.isEmpty ||
                      time == null ||
                      !time!.isAfter(DateTime.now())) {
                    message(ctx, 'Add a message and a future time.');
                    return;
                  }
                  Navigator.pop(ctx, true);
                },
              ),
            ],
          ),
        );
      },
    ),
  );
  note = noteCtrl.text.trim();
  noteCtrl.dispose();
  timeCtrl.dispose();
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
