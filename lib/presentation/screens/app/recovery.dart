import 'dart:convert';

import 'package:app/presentation/widgets/heading.dart';
import 'package:app/services/nutrition_plan.dart';

import '../diary/common.dart';
import '../diary/hydration.dart';

class RecoveryScreen extends StatefulWidget {
  const RecoveryScreen({super.key});

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  String? _planKey;
  Future<Map<String, dynamic>>? _planFuture;

  Widget _mealTile(
    String asset,
    String fallback,
    String label,
    VoidCallback tap,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: tap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                asset,
                height: 100,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Image.asset(
                  fallback,
                  height: 100,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final diary = DiaryScope.of(c);
    final payload = guidancePayload(diary);
    final keyPayload = {...payload}..remove('now_utc');
    final nextKey = jsonEncode(keyPayload);
    if (_planKey != nextKey) {
      _planKey = nextKey;
      _planFuture = requestNutritionPlan(payload);
    }

    final cachedPlan = (diary.data['backendPlan'] as Map?)
        ?.cast<String, dynamic>();

    return FutureBuilder<Map<String, dynamic>>(
      future: _planFuture,
      initialData: cachedPlan,
      builder: (context, snapshot) {
        final plan = snapshot.data ?? cachedPlan;
        final afterTargets =
            ((plan?['phases']?['After']?['targets'] as List?) ?? const [])
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
        final allTargets = ((plan?['all_targets'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

        final todayFoods = diary.today('foods');
        final loggedCarbs = todayFoods.fold<double>(
          0,
          (sum, e) => sum + ((e['carbs'] as num?)?.toDouble() ?? 0),
        );
        final loggedProtein = todayFoods.fold<double>(
          0,
          (sum, e) => sum + ((e['protein'] as num?)?.toDouble() ?? 0),
        );
        final weightKg = (diary.data['bodyWeightKg'] as num?)?.toDouble();

        final afterProtein = afterTargets
            .where((t) => t['nutrient'] == 'protein')
            .firstOrNull;
        final afterCarbs = afterTargets
            .where((t) => t['nutrient'] == 'carbohydrates')
            .firstOrNull;
        final afterFluid = afterTargets
            .where((t) => t['nutrient'] == 'fluid')
            .firstOrNull;

        final defaultProteinTarget = weightKg != null
            ? (weightKg * 0.35).round().clamp(20, 45)
            : 30;
        final defaultCarbTarget = weightKg != null
            ? (weightKg * 0.8).round().clamp(40, 90)
            : 55;
        final double remProtein = afterProtein != null
            ? ((afterProtein['remaining_amount'] as num?)?.toDouble() ?? 0)
            : (defaultProteinTarget - loggedProtein)
                  .clamp(0.0, defaultProteinTarget.toDouble())
                  .toDouble();
        final double remCarbs = afterCarbs != null
            ? ((afterCarbs['remaining_amount'] as num?)?.toDouble() ?? 0)
            : (defaultCarbTarget - loggedCarbs)
                  .clamp(0.0, defaultCarbTarget.toDouble())
                  .toDouble();
        final recoveryFoodDone = (afterProtein != null || afterCarbs != null)
            ? remProtein <= 1 && remCarbs <= 1
            : (todayFoods.isNotEmpty && remProtein <= 5 && remCarbs <= 10);

        final fluidGoalMl = afterFluid != null
            ? (((afterFluid['planned_amount'] as num?)?.toInt() ?? 500) +
                      diary.fluidMl -
                      ((afterFluid['consumed_amount'] as num?)?.toInt() ?? 0))
                  .clamp(1500, 5000)
            : weightKg != null
            ? (weightKg * 35).round().clamp(2000, 4500)
            : 2500;
        final remFluidMl = afterFluid != null
            ? ((afterFluid['remaining_amount'] as num?)?.round() ?? 0)
            : (fluidGoalMl - diary.fluidMl).clamp(0, fluidGoalMl);
        final fluidProgress = (diary.fluidMl / fluidGoalMl).clamp(0.0, 1.0);

        final recoveryHeadline = recoveryFoodDone
            ? 'Recovery meal target met'
            : _buildRecoveryHeadline(remProtein, remCarbs);
        final recoveryPortionHint = recoveryFoodDone
            ? 'Logged ${loggedProtein.round()} g protein · ${loggedCarbs.round()} g carbs today'
            : _portionSummary(remProtein, remCarbs);

        final timelineSteps = _buildNextSessionTimeline(
          c,
          diary: diary,
          allTargets: allTargets,
          remFluidMl: remFluidMl,
          remProtein: remProtein,
          remCarbs: remCarbs,
        );

        return DiaryPage([
          PrimaryHeading(text: 'Recover'),

          // Dynamic Recovery Nutrition Card
          Panel([
            Row(
              spacing: 8,
              children: [
                if (recoveryFoodDone)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xff4cd97b),
                    size: 20,
                  ),
                Expanded(
                  child: Text(
                    recoveryHeadline,
                    style: TextStyle(
                      fontFamily: 'Rubik',
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: recoveryFoodDone
                          ? const Color(0xff4cd97b)
                          : AppColor.fonts.primary,
                    ),
                  ),
                ),
              ],
            ),
            hint(recoveryPortionHint),
            Row(
              spacing: 10,
              children: [
                _mealTile(
                  'assets/images/nutrition/chicken_rice.jpg',
                  'assets/images/nutrition/post_training_recovery.jpg',
                  'Chicken & Rice Plate',
                  () => c.push('/app/recovery-nutrition'),
                ),
                _mealTile(
                  'assets/images/nutrition/rice_curry.jpg',
                  'assets/images/nutrition/pre_training_carbs.jpg',
                  'Rice & Curry Plate',
                  () => c.push('/app/recovery-nutrition'),
                ),
              ],
            ),
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff27ae60),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    onPressed: () => c.push('/app/recovery-nutrition'),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Open Plan',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColor.fonts.info,
                      side: const BorderSide(
                        color: AppColor.primary,
                        width: 1.4,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    onPressed: () => c.push('/app/add-food'),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Pick Food',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ]),

          // Dynamic Post-Workout Hydration Card
          Panel([
            const Row(
              spacing: 8,
              children: [
                Icon(
                  Icons.water_drop_rounded,
                  color: AppColor.primary,
                  size: 18,
                ),
                Expanded(
                  child: Text(
                    'Post-Workout Hydration',
                    style: TextStyle(
                      fontFamily: 'Rubik',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: AppColor.background),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: fluidProgress,
                      child: ColoredBox(
                        color: remFluidMl <= 0
                            ? const Color(0xff27ae60)
                            : AppColor.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: hint(
                    remFluidMl <= 0
                        ? '${volume(diary.fluidMl)} logged · Hydration on track'
                        : '${volume(diary.fluidMl)} logged · Drink ${volume(remFluidMl)} more (${(remFluidMl / 250).ceil()} ${(remFluidMl / 250).ceil() == 1 ? 'cup' : 'cups'})',
                  ),
                ),
                GestureDetector(
                  onTap: () => quickDrink(c),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.primary,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Text(
                      '+ Log Water',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ]),

          // Dynamic Next Session Plan Timeline Card (adapts to logged food & water)
          Panel([
            const Row(
              spacing: 8,
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  color: Colors.white70,
                  size: 16,
                ),
                Expanded(
                  child: Text(
                    'Next Session Plan',
                    style: TextStyle(
                      fontFamily: 'Rubik',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            for (final step in timelineSteps)
              _timelineItem(step.$1, step.$2, done: step.$3),
          ]),
        ]);
      },
    );
  }

  String _buildRecoveryHeadline(double remProtein, double remCarbs) {
    final parts = <String>[];
    if (remProtein > 1) parts.add('${remProtein.round()} g protein');
    if (remCarbs > 1) parts.add('${remCarbs.round()} g carbs');
    if (parts.isEmpty) return 'Take protein + carbs after training';
    return 'Remaining now: ${parts.join(' + ')}';
  }

  String _portionSummary(double remProtein, double remCarbs) {
    final parts = <String>[];
    if (remCarbs > 1) {
      final cups = (remCarbs / 45.0).clamp(0.5, 4.0);
      parts.add('≈ ${cups.toStringAsFixed(1)} cups cooked rice/carbs');
    }
    if (remProtein > 1) {
      final cups = (remProtein / 25.0).clamp(0.5, 3.0);
      parts.add('≈ ${cups.toStringAsFixed(1)} cup protein');
    }
    return parts.join(' · ');
  }

  List<(String, String, bool)> _buildNextSessionTimeline(
    BuildContext c, {
    required AthleteDiary diary,
    required List<Map<String, dynamic>> allTargets,
    required int remFluidMl,
    required double remProtein,
    required double remCarbs,
  }) {
    final steps = <(String, String, bool)>[];

    if (allTargets.isNotEmpty) {
      for (final t in allTargets.take(5)) {
        final done = t['status'] == 'completed';
        final unit = t['unit']?.toString() ?? 'g';
        final rem = ((t['remaining_amount'] as num?)?.toDouble() ?? 0).round();
        final consumed = ((t['consumed_amount'] as num?)?.toDouble() ?? 0)
            .round();
        final nutrient = t['nutrient']?.toString() ?? '';
        final window = t['timing_window_label']?.toString().trim();
        final when = (window != null && window.isNotEmpty)
            ? window
            : t['phase']?.toString() ?? 'Next';
        final label = t['label']?.toString() ?? 'Target';

        String desc;
        if (done) {
          desc = '$label complete ($consumed $unit logged)';
        } else if (nutrient == 'fluid') {
          final cups = (rem / 250).ceil().clamp(1, 8);
          desc = 'Drink ${volume(rem)} ($cups ${cups == 1 ? 'cup' : 'cups'})';
        } else if (nutrient == 'protein') {
          final cups = (rem / 25.0).clamp(0.5, 3.0);
          desc = '$rem g protein (≈ ${cups.toStringAsFixed(1)} cup)';
        } else {
          final plates = (rem / 65.0).clamp(0.5, 3.0);
          desc = '$rem g carbs (≈ ${plates.toStringAsFixed(1)} plate)';
        }
        steps.add((when, desc, done));
      }
      return steps;
    }

    // Dynamic fallback when no future workout is scheduled yet — adapts to actual logged food & water
    final now = DateTime.now();
    final upcoming = diary.workouts
        .where((w) => w['completed'] != true && entryTime(w).isAfter(now))
        .firstOrNull;

    if (remFluidMl > 0) {
      final nextSip = remFluidMl.clamp(250, 750);
      final cups = (nextSip / 250).ceil();
      steps.add((
        'Next 45 mins',
        'Drink ${volume(nextSip)} ($cups ${cups == 1 ? 'cup' : 'cups'}) · ${volume(remFluidMl)} left today',
        false,
      ));
    } else {
      steps.add((
        'Hydration',
        'Daily fluid target met (${volume(diary.fluidMl)} logged)',
        true,
      ));
    }

    if (remProtein > 1 || remCarbs > 1) {
      steps.add((
        'Next meal',
        '${remProtein > 1 ? '${remProtein.round()} g protein' : ''}'
            '${remProtein > 1 && remCarbs > 1 ? ' + ' : ''}'
            '${remCarbs > 1 ? '${remCarbs.round()} g carbs' : ''} '
            '(${_portionSummary(remProtein, remCarbs)})',
        false,
      ));
    } else {
      steps.add((
        'Recovery meal',
        'Logged for today — keep meals balanced',
        true,
      ));
    }

    if (upcoming != null) {
      final start = entryTime(upcoming);
      steps.add((
        'Before ${clockText(c, start)} (${upcoming['name']})',
        'Have familiar carbs 1–3 hrs prior & 500 ml water',
        false,
      ));
    } else {
      steps.add((
        'Before next session',
        'Schedule your next workout in Train to unlock exact meal times',
        false,
      ));
    }

    return steps;
  }

  Widget _timelineItem(String lead, String body, {bool done = false}) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 10,
    children: [
      Container(
        margin: const EdgeInsets.only(top: 4),
        width: 11,
        height: 11,
        decoration: BoxDecoration(
          color: done ? const Color(0xff27ae60) : AppColor.primary,
          shape: BoxShape.circle,
        ),
        child: done
            ? const Icon(Icons.check, size: 8, color: Colors.white)
            : null,
      ),
      Expanded(
        child: RichText(
          text: TextSpan(
            style: const TextStyle(fontFamily: 'Rubik', fontSize: 13.5),
            children: [
              TextSpan(
                text: '$lead — ',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: done ? const Color(0xff4cd97b) : Colors.white,
                ),
              ),
              TextSpan(
                text: body,
                style: TextStyle(color: AppColor.fonts.secondary),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
