import 'dart:async';

import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../diary/common.dart';
import '../diary/hydration.dart';
import '../diary/quick_bite_sheet.dart';
import '../diary/session_effort.dart';

class TrainingScreen extends StatefulWidget {
  const TrainingScreen({super.key});

  @override
  State<TrainingScreen> createState() => _TrainingScreenState();
}

class _TrainingScreenState extends State<TrainingScreen> {
  bool _workoutActive = false;
  DateTime? _startedAt;
  DateTime? _restStartedAt;
  Duration? _lastRestDuration;
  String? _postWorkoutRestNote;
  String? _lastSnack;
  Timer? _clock;

  final List<_ExerciseBlock> _exercises = [
    _ExerciseBlock('Barbell Bench Press', [
      _SetRow(1, 80, 8, done: true),
      _SetRow(2, 80, 8, done: true),
      _SetRow(3, 80, 8),
    ]),
    _ExerciseBlock('Incline Dumbbell Press', [
      _SetRow(1, 30, 10),
      _SetRow(2, 30, 10),
    ]),
  ];

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  void _onSetToggled(_SetRow row) {
    final now = DateTime.now();
    if (!_workoutActive) {
      _workoutActive = true;
      _startedAt ??= now;
      _clock ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
    setState(() {
      row.done = !row.done;
      if (row.done) {
        if (_restStartedAt != null) {
          _lastRestDuration = now.difference(_restStartedAt!);
        }
        _restStartedAt = now;
      }
    });
  }

  String _formatClock(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inMinutes)}:${two(d.inSeconds.remainder(60))}';
  }

  String _formatFriendlyDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60);
    if (m == 0) return '${s}s';
    return '${m}m ${s}s';
  }

  String _elapsedText() {
    final start = _startedAt;
    if (start == null) return '00:00:00';
    final d = DateTime.now().difference(start);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
  }

  @override
  Widget build(BuildContext context) {
    final diary = DiaryScope.of(context);
    final now = DateTime.now();
    final upcoming = diary.workouts
        .where(
          (w) =>
              w['completed'] != true &&
              entryTime(w)
                  .add(
                    Duration(minutes: (w['duration'] as num?)?.toInt() ?? 60),
                  )
                  .isAfter(now),
        )
        .toList();
    final activeSession = upcoming.firstOrNull;
    final unratedCompleted = diary.workouts
        .where(
          (s) =>
              s['completed'] == true &&
              diary.data['sessionEfforts']?[s['id']] == null,
        )
        .toList();

    return DiaryPage(
      [
        // Session header bar (Image 10)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColor.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 3,
                  children: [
                    Text(
                      activeSession?['name']?.toString() ??
                          'Upper Body Strength',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Rubik',
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      _workoutActive
                          ? _elapsedText()
                          : activeSession != null
                          ? '${stamp(context, entryTime(activeSession))} · ${activeSession['duration']} min'
                          : 'Tap a set or Start to begin',
                      style: TextStyle(
                        fontFamily: 'Rubik',
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _scheduleWorkoutSheet(context, diary),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    spacing: 4,
                    children: [
                      Icon(
                        LucideIcons.calendar_plus,
                        color: Colors.white,
                        size: 15,
                      ),
                      Text(
                        'Schedule',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Subtle hydration nudge bar (Image 10)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(0xff102235),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              Icon(Icons.water_drop_rounded, color: AppColor.primary, size: 16),
              Flexible(
                child: Text(
                  'Sip 250 ml water during rest.',
                  style: TextStyle(
                    color: Color(0xff7ec8ff),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Live Rest Timer between sets + Long-rest indicator
        if (_restStartedAt != null)
          Builder(
            builder: (_) {
              final restElapsed = DateTime.now().difference(_restStartedAt!);
              final isLongRest = restElapsed.inMinutes >= 3;
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: isLongRest
                      ? const Color(0xff332614)
                      : AppColor.secondary,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isLongRest
                        ? const Color(0xfff5a623)
                        : AppColor.primary,
                  ),
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      color: isLongRest
                          ? const Color(0xfff5a623)
                          : AppColor.primary,
                      size: 20,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            isLongRest
                                ? 'Long rest · ${_formatClock(restElapsed)}'
                                : 'Rest timer · ${_formatClock(restElapsed)}',
                            style: const TextStyle(
                              fontFamily: 'Rubik',
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                          hint(
                            isLongRest
                                ? 'Over 3 min rested — ready for your next set'
                                : 'Recommended rest: 2–3 min between sets',
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() {
                        _lastRestDuration = restElapsed;
                        _restStartedAt = null;
                      }),
                      child: Text(
                        'Next set',
                        style: TextStyle(
                          color: AppColor.fonts.info,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

        if (_lastRestDuration != null && _restStartedAt == null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _lastRestDuration!.inMinutes >= 3
                  ? const Color(0xff332614)
                  : AppColor.secondary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              spacing: 8,
              children: [
                Icon(
                  Icons.history_rounded,
                  size: 16,
                  color: _lastRestDuration!.inMinutes >= 3
                      ? const Color(0xfff5a623)
                      : AppColor.fonts.secondary,
                ),
                Expanded(
                  child: Text(
                    _lastRestDuration!.inMinutes >= 3
                        ? 'Previous rest: ${_formatFriendlyDuration(_lastRestDuration!)} (long rest)'
                        : 'Previous rest: ${_formatFriendlyDuration(_lastRestDuration!)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

        if (_postWorkoutRestNote != null)
          Panel([
            Row(
              spacing: 8,
              children: [
                const Icon(
                  Icons.bedtime_outlined,
                  color: AppColor.primary,
                  size: 20,
                ),
                Expanded(child: title('Post-workout rest')),
                GestureDetector(
                  onTap: () => setState(() => _postWorkoutRestNote = null),
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColor.fonts.secondary,
                  ),
                ),
              ],
            ),
            Text(
              _postWorkoutRestNote!,
              style: const TextStyle(fontSize: 14, height: 1.35),
            ),
          ]),

        for (final session in unratedCompleted)
          Panel([
            title('How hard was ${session['name']}?'),
            Button(
              text: 'Rate workout effort',
              onTap: () => collectSessionEffort(context, session),
            ),
          ]),

        // Exercise cards matching Image 10 (Barbell Bench Press, Incline Dumbbell Press)
        for (final block in _exercises)
          Panel([
            TertiaryHeading(text: block.name),
            Row(
              children: [
                _colHeader('SET', flex: 2),
                _colHeader('KG', flex: 3),
                _colHeader('REPS', flex: 3),
                _colHeader('DONE', flex: 2),
              ],
            ),
            for (final row in block.sets)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    _colValue('${row.setNumber}', flex: 2),
                    _colValue('${row.kg}', flex: 3),
                    _colValue('${row.reps}', flex: 3),
                    Expanded(
                      flex: 2,
                      child: Center(
                        child: GestureDetector(
                          onTap: () => _onSetToggled(row),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: row.done
                                  ? const Color(0xff2ea44f)
                                  : AppColor.background,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: row.done
                                    ? const Color(0xff2ea44f)
                                    : AppColor.fonts.secondary.withValues(
                                        alpha: 0.4,
                                      ),
                              ),
                            ),
                            child: row.done
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.black,
                                    size: 20,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ]),

        Button(
          text: 'Nutrition & Hydration Plan',
          variant: ButtonVariant.secondary,
          onTap: () => context.push('/app/nutrition'),
        ),
      ],
      // Sticky bottom action bar matching Image 10 (Water | Quick Bite | Finish Workout)
      footer: Row(
        spacing: 6,
        children: [
          _quickChip(
            icon: Icons.water_drop_rounded,
            label: 'Water',
            badge: volume(diary.fluidMl > 0 ? diary.fluidMl : 500),
            onTap: () => quickDrink(context),
          ),
          _quickChip(
            icon: Icons.restaurant_rounded,
            label: 'Bite',
            onTap: () async {
              final snack = await openQuickBiteSheet(context);
              if (snack != null && mounted) {
                setState(() => _lastSnack = snack);
              }
            },
          ),
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => _finishWorkout(context, diary, activeSession),
              child: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Finish Workout',
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Rubik',
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _colHeader(String text, {required int flex}) => Expanded(
    flex: flex,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: AppColor.fonts.secondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    ),
  );

  Widget _colValue(String text, {required int flex}) => Expanded(
    flex: flex,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontFamily: 'Rubik',
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _quickChip({
    required IconData icon,
    required String label,
    String? badge,
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Icon(icon, color: AppColor.primary, size: 15),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColor.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );

  Future<void> _finishWorkout(
    BuildContext context,
    AthleteDiary diary,
    Entry? activeSession,
  ) async {
    _clock?.cancel();
    _clock = null;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final elapsedMins = _startedAt != null
        ? DateTime.now().difference(_startedAt!).inMinutes.clamp(15, 240)
        : 60;

    Entry completed;
    bool ok;
    if (activeSession != null) {
      completed = {...activeSession, 'completed': true, 'completedAt': nowIso};
      ok = await save(
        context,
        () => diary.replace('workouts', activeSession, completed),
      );
    } else {
      completed = {
        'id': 'session-${DateTime.now().microsecondsSinceEpoch}',
        'name': 'Upper Body Strength',
        'type': 'Mixed Strength',
        'time': (_startedAt ?? DateTime.now()).toUtc().toIso8601String(),
        'duration': elapsedMins,
        'intensity': 8,
        'completed': true,
        'completedAt': nowIso,
      };
      ok = await save(context, () => diary.add('workouts', [completed]));
    }
    final elapsedLabel = _startedAt != null
        ? _elapsedText()
        : '${elapsedMins ~/ 60}:${(elapsedMins % 60).toString().padLeft(2, '0')}:00';
    final totalSets = _exercises.fold<int>(0, (n, e) => n + e.sets.length);
    final completedSets = _exercises.fold<int>(
      0,
      (n, e) => n + e.sets.where((s) => s.done).length,
    );
    if (mounted) {
      setState(() {
        _workoutActive = false;
        _startedAt = null;
        _restStartedAt = null;
        _postWorkoutRestNote = 'Rest 24–48 hours before training this muscle group again. Aim for 7–9 hours of sleep tonight and rehydrate steadily.';
      });
    }
    if (ok && context.mounted) {
      await openWorkoutDoneScreen(
        context,
        session: completed,
        elapsedText: elapsedLabel,
        completedSets: completedSets,
        totalSets: totalSets,
        lastSnack: _lastSnack,
      );
    }
  }

  Future<void> _scheduleWorkoutSheet(
    BuildContext context,
    AthleteDiary diary,
  ) async {
    final nameCtrl = TextEditingController(text: 'Upper Body Strength');
    final durationCtrl = TextEditingController(text: '60');
    var start = DateTime.now().add(const Duration(hours: 2));
    var intensity = 8;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColor.secondary,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                title('Schedule workout'),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Workout name'),
                ),
                TextField(
                  controller: durationCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Duration (minutes)',
                  ),
                ),
                Button(
                  text: 'Start time · ${stamp(ctx, start)}',
                  variant: ButtonVariant.secondary,
                  onTap: () async {
                    final picked = await pickTime(ctx, start, future: true);
                    if (picked != null && ctx.mounted) {
                      update(() => start = picked);
                    }
                  },
                ),
                hint('Planned effort (1–10): $intensity'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final v in [5, 6, 7, 8, 9, 10])
                      ChoiceChip(
                        label: Text('$v'),
                        selected: intensity == v,
                        showCheckmark: false,
                        backgroundColor: AppColor.background,
                        selectedColor: AppColor.primary,
                        onSelected: (_) => update(() => intensity = v),
                      ),
                  ],
                ),
                action('Save workout', () {
                  final dur = int.tryParse(durationCtrl.text.trim());
                  if (nameCtrl.text.trim().isEmpty ||
                      dur == null ||
                      dur < 10 ||
                      dur > 360) {
                    message(
                      ctx,
                      'Enter a workout name and 10–360 min duration.',
                    );
                    return;
                  }
                  Navigator.pop(ctx, true);
                }),
              ],
            ),
          ),
        ),
      ),
    );
    final name = nameCtrl.text.trim();
    final dur = int.tryParse(durationCtrl.text.trim()) ?? 60;
    nameCtrl.dispose();
    durationCtrl.dispose();

    if (confirmed == true && context.mounted) {
      await save(
        context,
        () => diary.add('workouts', [
          {
            'id': 'session-${DateTime.now().microsecondsSinceEpoch}',
            'name': name,
            'type': 'Mixed Strength',
            'time': start.toUtc().toIso8601String(),
            'duration': dur,
            'intensity': intensity,
            'completed': false,
          },
        ]),
      );
    }
  }
}

class _ExerciseBlock {
  _ExerciseBlock(this.name, this.sets);
  final String name;
  final List<_SetRow> sets;
}

class _SetRow {
  _SetRow(this.setNumber, this.kg, this.reps, {this.done = false});
  final int setNumber;
  final int kg;
  final int reps;
  bool done;
}
