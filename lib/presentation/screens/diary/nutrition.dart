import 'dart:async';
import 'dart:convert';

import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/screens/diary/food_picker.dart';
import 'package:app/presentation/screens/diary/widgets/feedback_card.dart';
import 'package:app/presentation/screens/diary/widgets/plan_hero.dart';
import 'package:app/presentation/screens/diary/widgets/quick_meal_chip.dart';
import 'package:app/presentation/screens/diary/widgets/selectable_tile.dart';
import 'package:app/presentation/screens/diary/widgets/target_card.dart';
import 'package:app/presentation/screens/diary/widgets/today_workout_card.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/date_input.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:app/presentation/shells/titled_screen/index.dart';
import 'package:app/utils/notifications.dart';
import 'package:app/services/nutrition_plan.dart';
import 'package:flutter/cupertino.dart' show CupertinoDatePickerMode;
import 'package:flutter_lucide/flutter_lucide.dart';

import 'common.dart';

const phases = ['Before', 'During', 'After'];
const _mealTimingOptions = <(String, String)>[
  ('FASTED_OR_EMPTY', 'Empty stomach'),
  ('LESS_THAN_1_HOUR', '< 1h ago'),
  ('1_TO_2_HOURS', '1–2h ago'),
  ('2_TO_4_HOURS', '2–4h ago'),
  ('MORE_THAN_4_HOURS', '4h+ ago'),
];

/// Opens the food picker, optionally pre-filled with a search term.
void _openFoodPicker(BuildContext c, {String? query}) => Navigator.push(
  c,
  MaterialPageRoute(
    builder: (_) => ColoredBox(
      color: AppColor.background,
      child: TitledScreenShell(
        title: 'Add Food',
        child: FoodPicker(
          requirement: query == null ? null : {'initialQuery': query},
        ),
      ),
    ),
  ),
);

class NutritionScreen extends StatefulWidget {
  const NutritionScreen({super.key, this.initialPhase = 0});
  final int initialPhase;
  @override
  State<NutritionScreen> createState() => _NutritionState();
}

class _NutritionState extends State<NutritionScreen> {
  static const _phaseTitles = [
    'Before your workout',
    'During your workout',
    'After your workout',
  ];

  late int phase = widget.initialPhase;
  Timer? _planClock;
  String? _requestKey;
  Future<Map<String, dynamic>>? _plan;

  @override
  void initState() {
    super.initState();
    _planClock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _planClock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final diary = DiaryScope.of(c);
    final now = DateTime.now();
    final upcoming = diary.workouts
        .where(
          (w) => entryTime(w)
              .add(Duration(minutes: (w['duration'] as num?)?.toInt() ?? 60))
              .isAfter(now),
        )
        .toList();
    final workout = upcoming.firstOrNull;
    final payload = guidancePayload(diary);
    final keyPayload = {...payload}..remove('now_utc');
    final key =
        '${jsonEncode(keyPayload)}|${now.millisecondsSinceEpoch ~/ 60000}';
    if (_requestKey != key) {
      _requestKey = key;
      _plan = requestNutritionPlan(payload);
    }

    return DiaryPage([
      TodayWorkoutCard(diary: diary, workout: workout),

      // Daily AC temperature quick-adjust chip ONLY for Indoor AC gyms
      if (diary.data['gym'] == 'Indoor AC')
        Panel([
          Row(
            children: [
              const Icon(
                LucideIcons.snowflake,
                color: AppColor.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  diary.data['gymTemperature'] != null
                      ? 'Indoor AC gym · ${diary.data['gymTemperature']} °C'
                      : 'Indoor AC gym · Set today’s temp',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              GestureDetector(
                onTap: () => openAcTempSheet(c, diary),
                child: Text(
                  'Adjust',
                  style: TextStyle(
                    color: AppColor.fonts.info,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ]),

      // Before / During / After segmented pill bar (Image 8)
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColor.secondary,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: SelectableTile(
                  // Athlete-facing labels; engine phase keys stay in `phases`.
                  label: const ['Before', 'Now', 'After'][i],
                  selected: phase == i,
                  pill: true,
                  background: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  onTap: () => setState(() => phase = i),
                ),
              ),
          ],
        ),
      ),

      // Primary actionable recommendation card (Image 8)
      Panel([
        FutureBuilder<Map<String, dynamic>>(
          future: _plan,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            // A failed refresh keeps showing the plan the diary saved last,
            // so one dropped request doesn't take the recommendation away.
            final stored = diary.data['backendPlan'];
            final plan =
                snapshot.data ??
                (stored is Map ? stored.cast<String, dynamic>() : null);
            if (plan == null) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  PlanHero(
                    headline: _phaseTitles[phase],
                    weightKg: diary.data['bodyWeightKg'] as num?,
                    onWeightTap: () => openWeightSheet(c, diary),
                  ),
                  hint(
                    [
                      'Have familiar carbs and water 1–3 hours before training.',
                      'Keep water handy and sip steadily between sets.',
                      'Include protein and carbs in your next meal and rehydrate steadily.',
                    ][phase],
                  ),
                  action('Choose food', () => c.push('/app/add-food')),
                ],
              );
            }

            final data = plan;
            final block = (data['phases']?[phases[phase]] as Map?)
                ?.cast<String, dynamic>();
            final targets = (block?['targets'] as List? ?? [])
                .cast<Map<String, dynamic>>();
            final missing = (data['missing_inputs'] as List? ?? [])
                .cast<String>();
            final feedback = (data['consumption_feedback'] as List? ?? [])
                .cast<Map<String, dynamic>>()
                .where(
                  (f) => f['phase'] == phases[phase] || f['phase'] == 'General',
                )
                .toList();
            // Two entries of the same food raise the same note twice.
            final noted = <String>{};
            feedback.retainWhere(
              (f) => noted.add('${f['title']}|${f['message']}'),
            );
            final planUpdated =
                data['plan_updated'] == true ||
                DateTime.tryParse(diary.data['planUpdated'] ?? '')?.isAfter(
                      DateTime.now().subtract(const Duration(minutes: 2)),
                    ) ==
                    true;
            final summary = block?['summary']?.toString();
            // The plan lists what is left as "30g carbs · 400ml fluid
            // remaining"; anything else is a sentence, not an amount.
            final amounts =
                targets.isNotEmpty && (summary?.endsWith(' remaining') ?? false)
                ? summary!.replaceAll(' remaining', '')
                : null;
            final fullDaySummary =
                data['full_day_summary'] as Map<String, dynamic>?;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                PlanHero(
                  headline: _phaseTitles[phase],
                  timing: targets.isEmpty
                      ? null
                      : block?['timing_label']?.toString(),
                  note: amounts == null ? summary : null,
                  amounts: amounts,
                  weightKg: diary.data['bodyWeightKg'] as num?,
                  onWeightTap: () => openWeightSheet(c, diary),
                ),
                if (planUpdated) hint('Plan updated just now'),

                // Context-aware consumption feedback cautions (e.g. heavy meal close to training)
                for (final item in feedback)
                  FeedbackCard(
                    titleText: item['title']?.toString() ?? 'Note',
                    bodyText: item['message']?.toString() ?? '',
                    severity: item['severity']?.toString() ?? 'info',
                  ),

                // Ask "When did you last eat?" ONLY when genuinely missing in Before phase
                if (phase == 0 && missing.contains('last_meal_timing'))
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColor.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 8,
                        children: [
                          const Text(
                            'When did you last eat?',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final (code, label) in _mealTimingOptions)
                                SelectableTile(
                                  label: label,
                                  pill: true,
                                  background: AppColor.secondary,
                                  selected:
                                      diary.data['lastMealTiming'] == code &&
                                      diary.data['lastMealTimingDay'] ==
                                          dayKey(now),
                                  onTap: () => save(
                                    c,
                                    () => diary.change({
                                      'lastMealTiming': code,
                                      'lastMealTimingDay': dayKey(now),
                                      'planUpdateReason':
                                          'last_meal_timing_set',
                                    }),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                // Actionable nutrient targets for this phase
                for (final target in targets) TargetCard(target: target),

                if (targets.isEmpty)
                  action('Choose food', () => c.push('/app/add-food')),

                if (phase != 1) hint('Quick picks'),
                if (phase == 0)
                  Row(
                    spacing: 10,
                    children: [
                      QuickMealChip(
                        icon: LucideIcons.wheat,
                        label: 'Rice & Curry',
                        onTap: () =>
                            _openFoodPicker(c, query: 'Rice and curry'),
                      ),
                      QuickMealChip(
                        icon: LucideIcons.croissant,
                        label: 'Oats & Banana',
                        onTap: () => _openFoodPicker(c, query: 'Oats'),
                      ),
                    ],
                  )
                else if (phase == 2)
                  Row(
                    spacing: 10,
                    children: [
                      QuickMealChip(
                        icon: LucideIcons.drumstick,
                        label: 'Chicken & Rice',
                        onTap: () =>
                            _openFoodPicker(c, query: 'Chicken breast'),
                      ),
                      QuickMealChip(
                        icon: LucideIcons.egg,
                        label: 'Eggs & Rice',
                        onTap: () => _openFoodPicker(c, query: 'Egg'),
                      ),
                    ],
                  ),

                // "See next plan" CTA right below recommendations
                Button(
                  text: phase == 0
                      ? 'See next plan · During workout →'
                      : phase == 1
                      ? 'See next plan · After workout →'
                      : 'See next plan · Before next workout →',
                  variant: ButtonVariant.secondary,
                  onTap: () => setState(() => phase = (phase + 1) % 3),
                ),

                if (fullDaySummary != null && fullDaySummary['enabled'] == true)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColor.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          TertiaryHeading(text: 'Full-day nutrition'),
                          if (fullDaySummary['protein_range_g'] != null)
                            Text(
                              'Daily protein: ${fullDaySummary['protein_range_g']} · Carbs: ${fullDaySummary['carbs_range_g']}',
                            )
                          else if (fullDaySummary['guidance'] != null)
                            hint(fullDaySummary['guidance']),
                          hint(
                            'Logged today: ${fullDaySummary['logged_today_protein_g']}g protein · ${fullDaySummary['logged_today_carbs_g']}g carbs',
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ]),
      Panel([
        link('Food history', Icons.history, () => c.push('/app/food-history')),
      ]),
    ]);
  }
}

/// [picked]'s hour and minute on the same day as [day].
DateTime onDayOf(DateTime day, DateTime picked) =>
    DateTime(day.year, day.month, day.day, picked.hour, picked.minute);

Future<void> editFood(BuildContext c, AthleteDiary diary, Entry e) async {
  final grams = TextEditingController(text: e['grams'].toString());
  var time = entryTime(e);
  final timeText = TextEditingController(text: stamp(c, time));
  final decision = await showAppBottomSheet<String>(
    c,
    child: Builder(
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          title(e['name']),
          TextInput(
            inputProperties: InputProperties(
              label: 'Amount (grams)',
              controller: grams,
            ),
            inputFormatters: [Input.digitsOnlyTextInputFormatter],
          ),
          DateInput(
            inputProperties: InputProperties(
              label: 'Time',
              controller: timeText,
            ),
            mode: CupertinoDatePickerMode.time,
            initialDate: time,
            format: (picked) => stamp(ctx, onDayOf(time, picked)),
            onChanged: (picked) => time = onDayOf(time, picked),
          ),
          Button(
            text: 'Save',
            onTap: () {
              if (positiveGrams(grams.text) == null) {
                message(ctx, 'Enter an amount in grams.');
                return;
              }
              if (time.isAfter(DateTime.now())) {
                message(ctx, 'Please select a time earlier than right now.');
                return;
              }
              Navigator.pop(ctx, 'save');
            },
          ),
          Button(
            text: 'Delete',
            variant: ButtonVariant.danger_secondary,
            onTap: () => Navigator.pop(ctx, 'delete'),
          ),
        ],
      ),
    ),
  );
  final n = positiveGrams(grams.text);
  if (decision != null && c.mounted) {
    await save(
      c,
      () => diary.replace(
        'foods',
        e,
        decision == 'delete'
            ? null
            : {...e, 'grams': n, 'time': time.toUtc().toIso8601String()},
      ),
    );
  }
  grams.dispose();
  timeText.dispose();
}
