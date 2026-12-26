import 'dart:async';

import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/utils/notifications.dart';

import 'common.dart';

class SleepScreen extends StatefulWidget {
  const SleepScreen({super.key, this.history = false});
  final bool history;
  @override
  State<SleepScreen> createState() => _SleepState();
}

class _SleepState extends State<SleepScreen> {
  Timer? ticker;
  String? pickedMood;
  String? quality;

  @override
  void initState() {
    super.initState();
    ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final diary = DiaryScope.of(context);
    final now = DateTime.now();
    final start = DateTime.tryParse(diary.data['bedtime'] ?? '')?.toLocal();
    final end = DateTime.tryParse(diary.data['wake'] ?? '')?.toLocal();
    final morning = end ?? now;
    final existingMood = diary.mood(morning);
    final activeMood = existingMood ?? pickedMood;
    final history = [...diary.entries('sleep')]
      ..sort((a, b) => entryTime(b).compareTo(entryTime(a)));
    final latest = history.firstOrNull;

    if (widget.history) {
      return DiaryPage([
        Panel([
          title('Sleep History'),
          if (history.isEmpty)
            hint('No sleep sessions logged yet.')
          else
            hint('Swipe left to delete a sleep log.'),
          for (final e in history)
            Dismissible(
              key: ValueKey('sleep-${e['id'] ?? e['time']}'),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 16),
                decoration: BoxDecoration(
                  color: AppColor.danger,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.delete_outline,
                  color: AppColor.fonts.primary,
                  size: 20,
                ),
              ),
              onDismissed: (_) =>
                  save(context, () => diary.replace('sleep', e, null)),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const _GlowingMoon(size: 30),
                title: Text(stamp(context, entryTime(e))),
                subtitle: Text(
                  '${clockText(context, DateTime.parse(e['start']))} – ${clockText(context, entryTime(e))} · ${e['quality']} · ${e['mood']}',
                ),
                trailing: Text(
                  durationText(
                    entryTime(e).difference(DateTime.parse(e['start'])),
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () => editNight(context, diary, e),
              ),
            ),
        ]),
      ]);
    }

    final Duration displayDuration;
    final String timeSubtitle;
    if (start != null) {
      displayDuration = (end ?? now).difference(start);
      timeSubtitle = end == null
          ? 'Sleeping since ${clockText(context, start)}'
          : '${clockText(context, start)} – ${clockText(context, end)}';
    } else if (latest != null) {
      final lastStart = DateTime.parse(latest['start']).toLocal();
      final lastEnd = entryTime(latest);
      displayDuration = lastEnd.difference(lastStart);
      timeSubtitle =
          'Last night · ${clockText(context, lastStart)} – ${clockText(context, lastEnd)}';
    } else {
      displayDuration = Duration.zero;
      timeSubtitle = 'No sleep logged yet';
    }

    final displayHours = displayDuration.inHours;
    final displayMins = displayDuration.inMinutes.remainder(60);
    final durationLabel = displayDuration == Duration.zero
        ? '0h 00m'
        : '${displayHours}h ${displayMins.toString().padLeft(2, '0')}m';

    final isSleeping = start != null && end == null;
    final hasMorningCheckIn = start != null && end != null;

    // The moon stands on its own (no card around it), so the tap target is
    // the first thing the athlete sees.
    final moonCard = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const SizedBox(height: 12),
        Center(
          child: GestureDetector(
            onTap: end != null || diary.saving
                ? null
                : () => save(
                    context,
                    () => diary.change(
                      start == null
                          ? {
                              'bedtime': DateTime.now()
                                  .toUtc()
                                  .toIso8601String(),
                            }
                          : {'wake': DateTime.now().toUtc().toIso8601String()},
                    ),
                  ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColor.background,
                border: Border.all(
                  color: AppColor.primary,
                  width: isSleeping ? 4 : 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColor.primary.withValues(
                      alpha: isSleeping ? 0.45 : 0.25,
                    ),
                    blurRadius: isSleeping ? 28 : 18,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 12,
                children: [
                  const _GlowingMoon(size: 92),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isSleeping ? AppColor.success : AppColor.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      end != null
                          ? 'Awake'
                          : isSleeping
                          ? "I'm Awake"
                          : 'Sleep',
                      style: TextStyle(
                        fontFamily: 'Rubik',
                        color: AppColor.fonts.primary,
                        fontSize: AppFont.normal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            durationLabel,
            style: const TextStyle(
              fontFamily: 'Rubik',
              fontSize: 42,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ),
        Center(child: hint(timeSubtitle)),
        if (end == null)
          Center(
            child: Text(
              isSleeping
                  ? 'Tap the moon when you wake up'
                  : 'Tap the moon when you go to bed',
              style: TextStyle(
                color: AppColor.fonts.info,
                fontSize: AppFont.normal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );

    if (!hasMorningCheckIn) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 32).clamp(0, double.infinity),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: moonCard,
              ),
            ),
          ),
        ),
      );
    }

    return DiaryPage([
      moonCard,

      // Morning check-in shown cleanly after waking
      Panel([
        title(
          existingMood == null
              ? 'How are you feeling today?'
              : 'Morning mood · $existingMood',
        ),
        if (existingMood == null)
          MoodPicker(
            selected: pickedMood,
            onSelect: (s) => setState(() => pickedMood = s),
          ),
        Row(
          spacing: 10,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Sleep\nQuality',
              style: TextStyle(
                color: AppColor.fonts.secondary,
                fontSize: AppFont.normal,
                fontWeight: FontWeight.w600,
              ),
            ),
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final q in qualities)
                    GestureDetector(
                      onTap: () => setState(() => quality = q),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: quality == q
                              ? AppColor.primary
                              : AppColor.background,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          q,
                          style: TextStyle(
                            fontSize: AppFont.normal,
                            fontWeight: FontWeight.w600,
                            color: quality == q
                                ? AppColor.fonts.primary
                                : AppColor.fonts.secondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(
          width: double.infinity,
          child: Button(
            text: 'Save Check-In',
            disabled: activeMood == null || quality == null || diary.saving,
            onTap: activeMood == null || quality == null || diary.saving
                ? null
                : () async {
                    if (await save(
                          context,
                          () => diary.change({
                            'bedtime': null,
                            'wake': null,
                            ...diary.moodPatch(morning, activeMood),
                            'sleep': [
                              {
                                'id': start.microsecondsSinceEpoch.toString(),
                                'start': start.toUtc().toIso8601String(),
                                'time': end.toUtc().toIso8601String(),
                                'quality': quality,
                                'mood': activeMood,
                              },
                              ...history,
                            ],
                          }),
                        ) &&
                        mounted) {
                      setState(() {
                        pickedMood = null;
                        quality = null;
                      });
                    }
                  },
          ),
        ),
      ]),
    ]);
  }
}

class _GlowingMoon extends StatelessWidget {
  const _GlowingMoon({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: const _MoonPainter()),
    );
  }
}

class _MoonPainter extends CustomPainter {
  const _MoonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.43;

    canvas.drawCircle(
      c,
      r * 1.18,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColor.primary.withValues(alpha: 0.42),
            AppColor.primary.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.18)),
    );

    final outer = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final cutout = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(c.dx + r * 0.42, c.dy - r * 0.22),
          radius: r * 0.85,
        ),
      );
    final crescent = Path.combine(PathOperation.difference, outer, cutout);

    canvas.drawPath(
      crescent,
      Paint()
        ..color = AppColor.primary.withValues(alpha: 0.28)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      crescent,
      Paint()
        ..color = AppColor.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.06
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_MoonPainter old) => false;
}

void editNight(BuildContext c, AthleteDiary d, Entry e) {
  var start = DateTime.parse(e['start']).toLocal();
  var end = entryTime(e);
  String quality = e['quality'] as String? ?? qualities.first;
  String mood = e['mood'] as String? ?? moods.first;

  Future<void> saveAndClose(BuildContext ctx) async {
    Navigator.pop(ctx);
    if (!c.mounted) return;
    await save(
      c,
      () => d.change({
        ...d.moodPatch(end, mood),
        'sleep': [
          for (final row in d.entries('sleep'))
            if (row['id'] == e['id'])
              {
                ...e,
                'start': start.toUtc().toIso8601String(),
                'time': end.toUtc().toIso8601String(),
                'quality': quality,
                'mood': mood,
              }
            else
              row,
        ],
      }),
    );
  }

  // The shared app sheet, not AlertDialog: the app root has no Material
  // theme, so an AlertDialog falls back to the light theme and renders dark
  // text on a white surface, out of place in the dark UI.
  showAppBottomSheet(
    c,
    child: StatefulBuilder(
      builder: (ctx, update) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          SecondaryHeading(text: 'Edit sleep'),
          for (final bed in [true, false])
            Button(
              text:
                  '${bed ? 'Bedtime' : 'Wake'} · ${stamp(ctx, bed ? start : end)}',
              variant: ButtonVariant.secondary,
              onTap: () async {
                final t = await pickTime(
                  ctx,
                  bed ? start : end,
                  allowPreviousDay: bed,
                );
                if (t != null && ctx.mounted) {
                  update(() {
                    if (bed) {
                      start = t;
                    } else {
                      end = t;
                    }
                  });
                }
              },
            ),
          hint('Morning mood'),
          MoodPicker(selected: mood, onSelect: (s) => update(() => mood = s)),
          hint('Sleep quality'),
          choices(qualities, quality, (s) => update(() => quality = s)),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: Button(
                  text: 'Cancel',
                  variant: ButtonVariant.secondary,
                  onTap: () => Navigator.pop(ctx),
                ),
              ),
              Expanded(
                child: Button(
                  text: 'Save',
                  disabled: end.isBefore(start),
                  onTap: end.isBefore(start) ? null : () => saveAndClose(ctx),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
