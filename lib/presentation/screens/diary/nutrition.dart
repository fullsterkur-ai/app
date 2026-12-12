import 'dart:async';
import 'dart:convert';

import 'package:app/core/clients/api.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/services/nutrition_plan.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import 'common.dart';
import 'hydration.dart';

const phases = ['Before', 'During', 'After'];
const photos = [
  'pre_training_carbs',
  'during_training_hydration',
  'post_training_recovery',
];

const _mealTimingOptions = <(String, String)>[
  ('FASTED_OR_EMPTY', 'Empty stomach'),
  ('LESS_THAN_1_HOUR', '< 1h ago'),
  ('1_TO_2_HOURS', '1–2h ago'),
  ('2_TO_4_HOURS', '2–4h ago'),
  ('MORE_THAN_4_HOURS', '4h+ ago'),
];

Widget phasePhoto(int phase) => ClipRRect(
  borderRadius: BorderRadius.circular(10),
  child: Image.asset(
    'assets/images/nutrition/${photos[phase]}.jpg',
    height: 124,
    width: double.infinity,
    fit: BoxFit.cover,
  ),
);

Widget _quickMealPhoto(
  BuildContext c,
  String asset,
  String label,
  String query,
) => Expanded(
  child: GestureDetector(
    onTap: () => Navigator.push(
      c,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: AppColor.background,
          appBar: AppBar(
            backgroundColor: AppColor.primary,
            title: const Text('Add Food'),
          ),
          body: FoodPicker(requirement: {'initialQuery': query}),
        ),
      ),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Stack(
        alignment: Alignment.bottomLeft,
        children: [
          Image.asset(
            asset,
            height: 112,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xdd000000)],
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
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
                  child: GestureDetector(
                    onTap: () => setState(() => phase = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: phase == i
                            ? AppColor.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        // Athlete-facing labels; engine phase keys stay in `phases`.
                        const ['Before', 'Now', 'After'][i],
                        style: TextStyle(
                          fontFamily: 'Rubik',
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: phase == i
                              ? Colors.white
                              : AppColor.fonts.secondary,
                        ),
                      ),
                    ),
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
                  color: phase == 1
                      ? AppColor.primary
                      : const Color(0xfff5a623),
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
                _quickMealPhoto(
                  c,
                  'assets/images/nutrition/rice_curry.jpg',
                  'Rice & Curry · Small Plate',
                  'Rice and curry',
                ),
                _quickMealPhoto(
                  c,
                  'assets/images/nutrition/banana_oats.jpg',
                  'Banana & Oats · 1 Bowl',
                  'Oats',
                ),
              ],
            )
          else if (phase == 2)
            Row(
              spacing: 10,
              children: [
                _quickMealPhoto(
                  c,
                  'assets/images/nutrition/chicken_rice.jpg',
                  'Chicken & Rice Plate',
                  'Chicken breast',
                ),
                _quickMealPhoto(
                  c,
                  'assets/images/nutrition/rice_curry.jpg',
                  'Rice & Curry + Eggs',
                  'Egg',
                ),
              ],
            )
          else
            phasePhoto(phase),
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
                    _feedbackCard(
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
                                  ChoiceChip(
                                    label: Text(
                                      label,
                                      style: TextStyle(
                                        fontFamily: 'Rubik',
                                        fontSize: 12.5,
                                        color: AppColor.fonts.primary,
                                      ),
                                    ),
                                    selected:
                                        diary.data['lastMealTiming'] == code &&
                                        diary.data['lastMealTimingDay'] ==
                                            dayKey(now),
                                    showCheckmark: false,
                                    backgroundColor: AppColor.secondary,
                                    selectedColor: AppColor.primary,
                                    onSelected: (_) => save(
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
                  for (final target in targets) _targetCard(c, target),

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
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Icon(Icons.delete_outline, color: Colors.white, size: 20),
                    Text(
                      'Delete',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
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

  Widget _portionMeasureStrip(Map<String, dynamic> target) {
    final nutrient = target['nutrient']?.toString() ?? '';
    final rem = (target['remaining_amount'] as num?)?.toDouble() ?? 0;
    if (rem <= 0) return const SizedBox.shrink();

    final bool isFluid = nutrient == 'fluid';
    final bool isProtein = nutrient == 'protein';
    final Color fill = isFluid
        ? AppColor.primary
        : isProtein
        ? const Color(0xff27ae60)
        : const Color(0xfff5a623);

    final int vesselCount;
    final double lastFill;
    final String friendlyLabel;
    if (isFluid) {
      final cups = rem / 250.0;
      vesselCount = cups.ceil().clamp(1, 4);
      lastFill = (cups - (vesselCount - 1)).clamp(0.25, 1.0);
      friendlyLabel =
          '≈ ${cups.toStringAsFixed(cups % 1 == 0 ? 0 : 1)} ${cups <= 1.1 ? 'cup' : 'cups'} (250 ml each)';
    } else if (isProtein) {
      final servings = rem / 25.0;
      vesselCount = servings.ceil().clamp(1, 3);
      lastFill = (servings - (vesselCount - 1)).clamp(0.3, 1.0);
      friendlyLabel =
          '≈ ${servings.toStringAsFixed(servings % 1 == 0 ? 0 : 1)} ${servings <= 1.1 ? 'cup' : 'cups'} protein (or ${(rem / 6.5).round()} eggs)';
    } else {
      final plates = rem / 65.0;
      final cups = rem / 45.0;
      vesselCount = cups.ceil().clamp(1, 3);
      lastFill = (cups - (vesselCount - 1)).clamp(0.3, 1.0);
      friendlyLabel =
          '≈ ${plates.toStringAsFixed(1)} plate (${cups.toStringAsFixed(1)} cups cooked carbs)';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        spacing: 10,
        children: [
          Row(
            spacing: 4,
            children: [
              for (var i = 0; i < vesselCount; i++)
                SizedBox(
                  width: isFluid ? 18 : 22,
                  height: 22,
                  child: CustomPaint(
                    painter: _FilledVesselPainter(
                      fillFraction: i == vesselCount - 1 ? lastFill : 1.0,
                      color: fill,
                      isPlate: !isFluid && !isProtein,
                    ),
                  ),
                ),
            ],
          ),
          Expanded(
            child: Text(
              friendlyLabel,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _feedbackCard({
    required String titleText,
    required String bodyText,
    required String severity,
  }) {
    final accent = switch (severity) {
      'danger' => AppColor.danger,
      'warning' => AppColor.warning,
      _ => AppColor.primary,
    };
    final titleColor = switch (severity) {
      'danger' => AppColor.fonts.danger,
      'warning' => AppColor.fonts.warning,
      _ => AppColor.fonts.info,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: accent, width: 4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              titleText,
              style: TextStyle(color: titleColor, fontWeight: FontWeight.bold),
            ),
            Text(
              bodyText,
              style: TextStyle(color: AppColor.fonts.primary, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }

  Widget _targetCard(BuildContext c, Map<String, dynamic> target) {
    final isFluid = target['nutrient'] == 'fluid';
    final completed = target['status'] == 'completed';
    final low = (target['range_low'] as num).toStringAsFixed(0);
    final high = (target['range_high'] as num).toStringAsFixed(0);
    final unit = target['unit']?.toString() ?? 'g';
    final remaining = (target['remaining_amount'] as num).toStringAsFixed(0);
    final options = (target['suggested_options'] as List? ?? []).cast<String>();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              children: [
                Icon(
                  isFluid ? LucideIcons.droplets : LucideIcons.utensils,
                  size: 16,
                  color: completed ? AppColor.fonts.success : AppColor.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    target['label']?.toString() ?? 'Target',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Text(
                  '$low–$high $unit',
                  style: TextStyle(
                    color: completed
                        ? AppColor.fonts.success
                        : AppColor.fonts.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            hint(
              '${target['timing_window_label'] ?? ''}'
              '${completed ? ' · Completed' : ' · $remaining $unit remaining'}',
            ),
            if (!completed) _portionMeasureStrip(target),
            if (!completed && options.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final opt in options)
                    GestureDetector(
                      onTap: () {
                        if (isFluid) {
                          quickDrink(c);
                        } else {
                          c.push(
                            '/app/add-food',
                            extra: {
                              'nutrient': target['nutrient'],
                              'remaining': target['remaining_amount'],
                              'initialQuery': opt
                                  .split('(')
                                  .first
                                  .split('/')
                                  .first
                                  .trim(),
                            },
                          );
                        }
                      },
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColor.secondary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text(
                            opt,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColor.fonts.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            if (!completed)
              Button(
                text: isFluid ? 'Add a drink' : 'Choose food',
                variant: ButtonVariant.secondary,
                onTap: () {
                  if (isFluid) {
                    quickDrink(c);
                  } else {
                    c.push(
                      '/app/add-food',
                      extra: {
                        'nutrient': target['nutrient'],
                        'remaining': target['remaining_amount'],
                      },
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> editFood(BuildContext c, AthleteDiary diary, Entry e) async {
  final grams = TextEditingController(text: e['grams'].toString());
  var time = entryTime(e);
  final decision = await showDialog<String>(
    context: c,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) => AlertDialog(
        backgroundColor: AppColor.secondary,
        title: Text(e['name']),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            TextField(
              controller: grams,
              decoration: const InputDecoration(labelText: 'Amount (grams)'),
              keyboardType: TextInputType.number,
              onChanged: (_) => update(() {}),
            ),
            Button(
              text: 'Time · ${stamp(ctx, time)}',
              variant: ButtonVariant.secondary,
              onTap: () async {
                final t = await pickTime(ctx, time);
                if (t != null && ctx.mounted) update(() => time = t);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'delete'),
            child: Text(
              'Delete',
              style: TextStyle(color: AppColor.fonts.danger),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: positiveGrams(grams.text) == null
                ? null
                : () => Navigator.pop(ctx, 'save'),
            child: const Text('Save'),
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
}

double? positiveGrams(String text) {
  final n = double.tryParse(text);
  return n != null && n.isFinite && n > 0 ? n : null;
}

double? portionGrams(double remaining, double? per100) =>
    remaining.isFinite &&
        remaining > 0 &&
        per100 != null &&
        per100.isFinite &&
        per100 > 0
    ? remaining * 100 / per100
    : null;

class _FilledVesselPainter extends CustomPainter {
  const _FilledVesselPainter({
    required this.fillFraction,
    required this.color,
    this.isPlate = false,
  });

  final double fillFraction;
  final Color color;
  final bool isPlate;

  @override
  void paint(Canvas canvas, Size size) {
    if (isPlate) {
      final center = Offset(size.width / 2, size.height / 2);
      final r = size.width * 0.44;
      canvas.drawCircle(
        center,
        r,
        Paint()..color = color.withValues(alpha: 0.16),
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r * 0.78),
        -1.57,
        6.283 * fillFraction.clamp(0.15, 1.0),
        true,
        Paint()..color = color,
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      return;
    }

    final cup = Path()
      ..moveTo(2, 2)
      ..lineTo(size.width - 2, 2)
      ..lineTo(size.width - 4.5, size.height - 2)
      ..lineTo(4.5, size.height - 2)
      ..close();
    canvas.drawPath(cup, Paint()..color = color.withValues(alpha: 0.15));
    canvas.save();
    canvas.clipPath(cup);
    final fillTop = size.height * (1.0 - fillFraction.clamp(0.15, 1.0));
    canvas.drawRect(
      Rect.fromLTRB(0, fillTop, size.width, size.height),
      Paint()..color = color,
    );
    canvas.restore();
    canvas.drawPath(
      cup,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(_FilledVesselPainter old) =>
      old.fillFraction != fillFraction ||
      old.color != color ||
      old.isPlate != isPlate;
}

class FoodPicker extends StatefulWidget {
  const FoodPicker({super.key, this.requirement});
  final Entry? requirement;
  @override
  State<FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<FoodPicker> {
  final query = TextEditingController(), amount = TextEditingController();
  final combined = <Entry>[];
  String? category, problem;
  Entry? selected;
  List<Entry> results = [];
  bool loading = false;
  bool showNutritionDetails = false;
  int revision = 0;
  Timer? debounce;
  ApiClient? client;
  DateTime? time;

  @override
  void initState() {
    super.initState();
    final initialQ = widget.requirement?['initialQuery'];
    if (initialQ is String && initialQ.trim().isNotEmpty) {
      query.text = initialQ.trim();
    }
    search(initial: true);
  }

  @override
  void dispose() {
    revision++;
    debounce?.cancel();
    query.dispose();
    amount.dispose();
    super.dispose();
  }

  void search({bool initial = false}) {
    debounce?.cancel();
    final id = ++revision;
    final q = query.text.trim();
    setState(() {
      results = [];
      problem = null;
      loading = true;
    });
    debounce = Timer(Duration(milliseconds: initial ? 10 : 250), () async {
      try {
        client ??= ApiClient();
        final uri = Uri(
          path: '/environment-nutrition/foods',
          queryParameters: {
            if (q.isNotEmpty) 'q': q,
            if (category != null) 'category': category!,
          },
        );
        final r = await client!.get(uri.toString());
        if (!r.success) throw StateError('search');
        final foods = (r.apiResponseBody['foods'] as List).cast<Entry>();
        if (mounted && id == revision) {
          setState(() {
            results = foods;
            loading = false;
          });
        }
      } catch (_) {
        if (mounted && id == revision) {
          setState(() {
            loading = false;
            if (!initial) {
              problem = 'Could not load foods right now. You can still type any meal above and save its weight.';
            }
          });
        }
      }
    });
  }

  void selectFood(Entry food) {
    setState(() {
      selected = food;
      showNutritionDetails = false;
      final target = widget.requirement;
      double? portion;
      if (target != null &&
          target['nutrient'] != null &&
          target['remaining'] is num) {
        final key = target['nutrient'];
        final logged = combined.fold<double>(
          0,
          (n, row) =>
              n +
              ((row['per100']?[key] as num?) ?? 0) *
                  (row['grams'] as num) /
                  100,
        );
        portion = portionGrams(
          (target['remaining'] as num).toDouble() - logged,
          (food[key] as num?)?.toDouble(),
        );
      }
      amount.text =
          portion?.toStringAsFixed(0) ??
          food['servingGrams']?.toString() ??
          '150';
    });
  }

  Entry? item() {
    final grams = positiveGrams(amount.text);
    return selected == null || grams == null
        ? null
        : {
            'name': selected!['name'],
            'foodId': selected!['id'],
            'source': selected!['source'],
            'grams': grams,
            'per100': {
              for (final key in ['carbs', 'protein', 'fat'])
                key: selected![key],
            },
          };
  }

  String? _familiarServingText(Entry food, double? grams) {
    final servingGrams = food['servingGrams'];
    final servingName = food['servingName'];
    if (grams == null || servingGrams is! num || servingGrams <= 0) return null;
    final units = grams / servingGrams;
    final label = servingName?.toString() ?? 'serving';
    return '≈ ${units.toStringAsFixed(1)} × $label (${servingGrams.toStringAsFixed(0)} g each)';
  }

  @override
  Widget build(BuildContext c) {
    final diary = DiaryScope.of(c),
        grams = positiveGrams(amount.text),
        row = item(),
        food = selected,
        req = widget.requirement;

    return DiaryPage(
      [
        if (req != null && req['nutrient'] != null && req['remaining'] is num)
          Panel([
            Text(
              'Remaining target: ${(req['remaining'] as num).toStringAsFixed(0)} g ${req['nutrient']}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            hint('Select a food below to see a suggested portion.'),
          ]),
        TextField(
          controller: query,
          onChanged: (_) => search(),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            labelText: 'Search food or meal...',
          ),
        ),
        if (query.text.trim().isEmpty && selected == null)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.25,
            children: [
              for (final item in const [
                (
                  'Rice & Curry',
                  'Rice',
                  'assets/images/nutrition/rice_curry.jpg',
                ),
                (
                  'String Hoppers',
                  'String hoppers',
                  'assets/images/nutrition/string_hoppers.jpg',
                ),
                (
                  'Banana & Oats',
                  'Oats',
                  'assets/images/nutrition/banana_oats.jpg',
                ),
                (
                  'Chicken & Rice',
                  'Chicken breast',
                  'assets/images/nutrition/chicken_rice.jpg',
                ),
              ])
                GestureDetector(
                  onTap: () {
                    query.text = item.$2;
                    search();
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      color: AppColor.secondary,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Image.asset(item.$3, fit: BoxFit.cover),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            child: Text(
                              item.$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 8,
            children: [
              for (final cat in [
                'Carbohydrates',
                'Protein',
                'Fats',
                'Fruits',
                'Vegetables',
              ])
                ChoiceChip(
                  label: Text(
                    cat == 'Carbohydrates' ? 'Carbs' : cat,
                    style: TextStyle(
                      fontFamily: 'Rubik',
                      color: AppColor.fonts.primary,
                    ),
                  ),
                  selected: category == cat,
                  showCheckmark: false,
                  backgroundColor: AppColor.secondary,
                  selectedColor: AppColor.primary,
                  onSelected: (on) {
                    setState(() => category = on ? cat : null);
                    search();
                  },
                ),
            ],
          ),
        ),
        if (food != null)
          Panel([
            title(food['name']),
            if (_familiarServingText(food, grams) != null)
              hint(_familiarServingText(food, grams)!),
            hint('Choose by cup, plate, or grams'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final unit in [
                  if (food['servingGrams'] is num &&
                      (food['servingGrams'] as num) > 0)
                    (
                      '${food['servingName'] ?? '1 serving'} (${(food['servingGrams'] as num).toStringAsFixed(0)}g)',
                      (food['servingGrams'] as num).toDouble(),
                    ),
                  ('½ Cup (80g)', 80.0),
                  ('1 Cup (160g)', 160.0),
                  ('Small Plate (150g)', 150.0),
                  ('1 Plate (250g)', 250.0),
                  ('Large Plate (350g)', 350.0),
                  ('2 Spoons (40g)', 40.0),
                ])
                  GestureDetector(
                    onTap: () => setState(
                      () => amount.text = unit.$2.toStringAsFixed(0),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: grams != null && (grams - unit.$2).abs() < 1
                            ? AppColor.primary
                            : AppColor.background,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        unit.$1,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: grams != null && (grams - unit.$2).abs() < 1
                              ? Colors.white
                              : AppColor.fonts.secondary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Row(
              spacing: 8,
              children: [
                IconButton(
                  onPressed: grams == null
                      ? null
                      : () => setState(
                          () => amount.text = (grams - 10)
                              .clamp(10, double.infinity)
                              .toStringAsFixed(0),
                        ),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Expanded(
                  child: TextField(
                    controller: amount,
                    onChanged: (_) => setState(() {}),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Amount eaten (grams)',
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(
                    () => amount.text = ((grams ?? 0) + 10).toStringAsFixed(0),
                  ),
                  icon: const Icon(Icons.add_circle, color: AppColor.primary),
                ),
              ],
            ),
            if (grams != null &&
                (food['carbs'] != null ||
                    food['protein'] != null ||
                    food['fat'] != null)) ...[
              GestureDetector(
                onTap: () => setState(
                  () => showNutritionDetails = !showNutritionDetails,
                ),
                child: Text(
                  showNutritionDetails
                      ? 'Hide nutrition details'
                      : 'Show nutrition details',
                  style: TextStyle(
                    color: AppColor.fonts.info,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (showNutritionDetails)
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    if (food['carbs'] != null)
                      hint(
                        'Carbs: ${(grams * (food['carbs'] as num) / 100).toStringAsFixed(1)} g',
                      ),
                    if (food['protein'] != null)
                      hint(
                        'Protein: ${(grams * (food['protein'] as num) / 100).toStringAsFixed(1)} g',
                      ),
                    if (food['fat'] != null)
                      hint(
                        'Fat: ${(grams * (food['fat'] as num) / 100).toStringAsFixed(1)} g',
                      ),
                  ],
                ),
            ],
            Button(
              text: '+ Combine another item',
              variant: ButtonVariant.secondary,
              disabled: row == null,
              onTap: () => setState(() {
                combined.add(row!);
                selected = null;
                query.clear();
                amount.clear();
                search(initial: true);
              }),
            ),
          ]),
        if (combined.isNotEmpty)
          Panel([
            title('Combined meal'),
            for (final e in combined)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(e['name']),
                subtitle: hint('${e['grams']} g'),
                trailing: IconButton(
                  onPressed: () => setState(() => combined.remove(e)),
                  icon: const Icon(Icons.close),
                ),
              ),
          ]),
        Panel([
          hint('When did you eat?'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final preset in const [
                ('Just now', 0),
                ('30m ago', 30),
                ('1 hr ago', 60),
                ('2+ hrs ago', 130),
              ])
                GestureDetector(
                  onTap: () => setState(() {
                    time = preset.$2 == 0
                        ? null
                        : DateTime.now().subtract(Duration(minutes: preset.$2));
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (preset.$2 == 0 && time == null) ||
                              (preset.$2 > 0 &&
                                  time != null &&
                                  (DateTime.now().difference(time!).inMinutes -
                                              preset.$2)
                                          .abs() <=
                                      10)
                          ? AppColor.primary
                          : AppColor.background,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      preset.$1,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color:
                            (preset.$2 == 0 && time == null) ||
                                (preset.$2 > 0 &&
                                    time != null &&
                                    (DateTime.now()
                                                    .difference(time!)
                                                    .inMinutes -
                                                preset.$2)
                                            .abs() <=
                                        10)
                            ? Colors.white
                            : AppColor.fonts.secondary,
                      ),
                    ),
                  ),
                ),
              GestureDetector(
                onTap: () async {
                  final t = await pickTime(c, time ?? DateTime.now());
                  if (t != null && mounted) setState(() => time = t);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColor.background,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    time == null ? 'Custom time' : clockText(c, time!),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColor.fonts.info,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ]),
        if (query.text.trim().isNotEmpty)
          Button(
            text: 'Log “${query.text.trim()}” by weight',
            variant: ButtonVariant.secondary,
            onTap: () => selectFood({'name': query.text.trim()}),
          ),
        TertiaryHeading(
          text: query.text.trim().isEmpty && category == null
              ? 'Common foods'
              : 'Matching foods',
        ),
        if (loading)
          const LinearProgressIndicator()
        else if (problem != null)
          hint(problem!)
        else if (results.isEmpty)
          hint('No matching food found — tap above to log your custom meal.'),
        if (results.isNotEmpty)
          Panel([
            for (var i = 0; i < results.length; i++) ...[
              link(
                results[i]['name'],
                Icons.restaurant_menu,
                () => selectFood(results[i]),
                subtitle: results[i]['source'],
              ),
              if (i < results.length - 1)
                Divider(
                  color: AppColor.fonts.secondary.withValues(alpha: 0.2),
                  height: 1,
                ),
            ],
          ]),
      ],
      footer: action(
        'I ate this',
        diary.saving ||
                (food != null && row == null) ||
                (row == null && combined.isEmpty)
            ? null
            : () async {
                final now = DateTime.now(), items = [...combined, ?row];
                if (await save(
                      c,
                      () => diary.add('foods', [
                        for (var i = 0; i < items.length; i++)
                          {
                            ...items[i],
                            'id': '${now.microsecondsSinceEpoch}-$i',
                            'time': (time ?? now).toUtc().toIso8601String(),
                          },
                      ]),
                    ) &&
                    c.mounted) {
                  message(c, 'Food recorded');
                  if (c.canPop()) {
                    c.pop();
                  } else {
                    c.go('/app/nutrition');
                  }
                }
              },
      ),
    );
  }
}
