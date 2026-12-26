import 'dart:async';
import 'dart:convert';

import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/screens/diary/food_picker.dart';
import 'package:app/presentation/screens/diary/widgets/feedback_card.dart';
import 'package:app/presentation/screens/diary/widgets/phase_banner.dart';
import 'package:app/presentation/screens/diary/widgets/quick_meal_chip.dart';
import 'package:app/presentation/screens/diary/widgets/selectable_tile.dart';
import 'package:app/presentation/screens/diary/widgets/target_card.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:app/presentation/shells/titled_screen/index.dart';
import 'package:app/utils/notifications.dart';
import 'package:app/services/nutrition_plan.dart';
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
  const NutritionScreen({
    super.key,
    this.history = false,
    this.initialPhase = 0,
  });
  final bool history;
  final int initialPhase;
  @override
  State<NutritionScreen> createState() => _NutritionState();
}

class _NutritionState extends State<NutritionScreen> {
  late int phase = widget.initialPhase;
  Timer? _planClock;
  String? _requestKey;
  Future<Map<String, dynamic>>? _plan;

  @override
  void initState() {
    super.initState();
    if (widget.history) return;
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
    if (!widget.history && _requestKey != key) {
      _requestKey = key;
      _plan = requestNutritionPlan(payload);
    }

    final rows = [
      ...(widget.history ? diary.entries('foods') : diary.today('foods')),
    ]..sort((a, b) => entryTime(b).compareTo(entryTime(a)));

    return DiaryPage([
      if (!widget.history) ...[
        if (workout != null)
          Panel([
            Row(
              spacing: 10,
              children: [
                const Icon(
                  LucideIcons.dumbbell,
                  color: AppColor.primary,
                  size: 18,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      title(workout['name']),
                      hint(
                        '${stamp(c, entryTime(workout))} · ${workout['duration']} min',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ]),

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
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: phase == 1 ? AppColor.primary : AppColor.warning,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: title(
                  [
                    'Before Workout Fuel',
                    'Intra-Workout Fuel & Fluid',
                    'After Workout Recovery',
                  ][phase],
                ),
              ),
            ],
          ),
          if (phase == 0)
            Row(
              spacing: 10,
              children: [
                QuickMealChip(
                  icon: LucideIcons.wheat,
                  label: 'Rice & Curry',
                  onTap: () => _openFoodPicker(c, query: 'Rice and curry'),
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
                  onTap: () => _openFoodPicker(c, query: 'Chicken breast'),
                ),
                QuickMealChip(
                  icon: LucideIcons.egg,
                  label: 'Eggs & Rice',
                  onTap: () => _openFoodPicker(c, query: 'Egg'),
                ),
              ],
            )
          else
            PhaseBanner(phase: phase),
          FutureBuilder<Map<String, dynamic>>(
            future: _plan,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError || snapshot.data == null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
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

              final data = snapshot.data!;
              final block = (data['phases']?[phases[phase]] as Map?)
                  ?.cast<String, dynamic>();
              final targets = (block?['targets'] as List? ?? [])
                  .cast<Map<String, dynamic>>();
              final missing = (data['missing_inputs'] as List? ?? [])
                  .cast<String>();
              final feedback = (data['consumption_feedback'] as List? ?? [])
                  .cast<Map<String, dynamic>>()
                  .where(
                    (f) =>
                        f['phase'] == phases[phase] || f['phase'] == 'General',
                  )
                  .toList();
              final planUpdated =
                  data['plan_updated'] == true ||
                  DateTime.tryParse(diary.data['planUpdated'] ?? '')?.isAfter(
                        DateTime.now().subtract(const Duration(minutes: 2)),
                      ) ==
                      true;
              final fullDaySummary =
                  data['full_day_summary'] as Map<String, dynamic>?;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  if (planUpdated)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColor.background,
                        borderRadius: BorderRadius.circular(8),
                        border: const Border(
                          left: BorderSide(color: AppColor.primary, width: 3),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Text(
                          'Plan updated',
                          style: TextStyle(
                            color: AppColor.fonts.info,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),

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

                  // Optional body weight prompt ONLY when missing
                  if (missing.contains('body_weight_kg'))
                    GestureDetector(
                      onTap: () => openWeightSheet(c, diary),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColor.background,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            spacing: 8,
                            children: [
                              const Icon(
                                LucideIcons.scale,
                                size: 16,
                                color: AppColor.primary,
                              ),
                              Expanded(
                                child: hint(
                                  'Add body weight for tailored gram & fluid targets',
                                ),
                              ),
                              Text(
                                'Add',
                                style: TextStyle(
                                  color: AppColor.fonts.info,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  if (block?['summary'] != null) hint(block!['summary']),

                  // Actionable nutrient targets for this phase
                  for (final target in targets) TargetCard(target: target),

                  if (targets.isEmpty)
                    action('Choose food', () => c.push('/app/add-food')),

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

                  if (fullDaySummary != null &&
                      fullDaySummary['enabled'] == true)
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
      ],

      // Food History (in Settings -> Food History) with swipe-to-delete
      if (widget.history)
        Panel([
          title('Logged meals'),
          if (rows.isEmpty)
            hint('Nothing logged yet.')
          else
            hint('Swipe left on any meal to delete it.'),
          for (final e in rows)
            Dismissible(
              key: ValueKey('food-${e['id'] ?? e['time']}-${e['name']}'),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 16),
                decoration: BoxDecoration(
                  color: AppColor.danger,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Icon(
                      Icons.delete_outline,
                      color: AppColor.fonts.primary,
                      size: 20,
                    ),
                    const Text(
                      'Delete',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              onDismissed: (_) =>
                  save(c, () => diary.replace('foods', e, null)),
              child: link(
                e['name'],
                Icons.restaurant,
                () => editFood(c, diary, e),
                subtitle: '${e['grams']} g · ${stamp(c, entryTime(e))}',
              ),
            ),
        ]),
    ]);
  }
}

Future<void> editFood(BuildContext c, AthleteDiary diary, Entry e) async {
  final grams = TextEditingController(text: e['grams'].toString());
  var time = entryTime(e);
  final decision = await showAppBottomSheet<String>(
    c,
    child: StatefulBuilder(
      builder: (ctx, update) => Column(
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
          Button(
            text: 'Time · ${stamp(ctx, time)}',
            variant: ButtonVariant.secondary,
            onTap: () async {
              final t = await pickTime(ctx, time);
              if (t != null && ctx.mounted) update(() => time = t);
            },
          ),
          Button(
            text: 'Save',
            onTap: () {
              if (positiveGrams(grams.text) == null) {
                message(ctx, 'Enter an amount in grams.');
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
}
