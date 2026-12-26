import 'package:app/presentation/screens/diary/common.dart';
import 'package:app/presentation/screens/diary/widgets/selectable_tile.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

const _durations = [30, 45, 60, 90];
const _efforts = <(String, int)>[
  ('Easy', 3),
  ('Moderate', 5),
  ('Hard', 7),
  ('Very hard', 9),
];

String _effortLabel(num? intensity) {
  if (intensity == null) return '';
  final match = _efforts.lastWhere(
    (e) => intensity >= e.$2,
    orElse: () => _efforts.first,
  );
  return match.$1;
}

/// The next workout today, or a prompt to add one. The plan's Before, During
/// and After amounts are timed around this session, so without it the screen
/// can only give general tips.
class TodayWorkoutCard extends StatelessWidget {
  const TodayWorkoutCard({super.key, required this.diary, this.workout});

  final AthleteDiary diary;
  final Entry? workout;

  @override
  Widget build(BuildContext c) {
    final w = workout;
    if (w == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: AppColor.secondary,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColor.primary, width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Row(
                spacing: 10,
                children: [
                  const Icon(
                    LucideIcons.dumbbell,
                    color: AppColor.primary,
                    size: 20,
                  ),
                  Expanded(child: title('When do you train today?')),
                ],
              ),
              hint(
                'Add your workout and we will plan what to eat and drink '
                'before, during and after it.',
              ),
              Button(
                text: "Add today's workout",
                onTap: () => openWorkoutSheet(c, diary),
              ),
            ],
          ),
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            const Icon(LucideIcons.dumbbell, color: AppColor.primary, size: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    "Today's workout · ${clockText(c, entryTime(w))}",
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  hint(
                    [
                      '${w['duration']} min',
                      if (_effortLabel(w['intensity'] as num?).isNotEmpty)
                        _effortLabel(w['intensity'] as num?),
                    ].join(' · '),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => openWorkoutSheet(c, diary, edit: w),
              child: Text(
                'Edit',
                style: TextStyle(
                  color: AppColor.fonts.info,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lets the athlete set (or change) when they train today, for how long and
/// how hard they plan it to be.
Future<void> openWorkoutSheet(
  BuildContext c,
  AthleteDiary diary, {
  Entry? edit,
}) async {
  final now = DateTime.now();
  var time = edit == null
      ? DateTime(now.year, now.month, now.day, now.hour + 2)
      : entryTime(edit);
  var duration = (edit?['duration'] as num?)?.toInt() ?? 60;
  var intensity = (edit?['intensity'] as num?)?.toInt() ?? 7;

  final decision = await showAppBottomSheet<String>(
    c,
    child: StatefulBuilder(
      builder: (ctx, update) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          title(edit == null ? "Today's workout" : 'Change workout'),
          Button(
            text: 'Start time · ${clockText(ctx, time)}',
            variant: ButtonVariant.secondary,
            onTap: () async {
              final t = await pickTime(
                ctx,
                time,
                future: true,
                helpText: 'When does your workout start?',
              );
              if (t != null && ctx.mounted) update(() => time = t);
            },
          ),
          hint('How long?'),
          Row(
            spacing: 8,
            children: [
              for (final d in _durations)
                Expanded(
                  child: SelectableTile(
                    label: '$d min',
                    pill: true,
                    selected: duration == d,
                    background: AppColor.background,
                    onTap: () => update(() => duration = d),
                  ),
                ),
            ],
          ),
          hint('How hard will it be?'),
          Row(
            spacing: 8,
            children: [
              for (final (label, value) in _efforts)
                Expanded(
                  child: SelectableTile(
                    label: label,
                    pill: true,
                    selected: intensity == value,
                    background: AppColor.background,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    onTap: () => update(() => intensity = value),
                  ),
                ),
            ],
          ),
          Button(text: 'Save', onTap: () => Navigator.pop(ctx, 'save')),
          if (edit != null)
            Button(
              text: 'Remove workout',
              variant: ButtonVariant.danger_secondary,
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
        ],
      ),
    ),
  );
  if (decision == null || !c.mounted) return;

  final id = edit?['id'] ?? DateTime.now().microsecondsSinceEpoch.toString();
  final others = diary.workouts.where((w) => w['id'] != id).toList();
  await save(
    c,
    () => diary.updateWorkoutSchedule([
      ...others,
      if (decision == 'save')
        {
          'id': id,
          'name': 'Workout',
          'type': 'Strength training',
          'time': time.toUtc().toIso8601String(),
          'duration': duration,
          'intensity': intensity,
          'completed': false,
        },
    ]),
  );
}
