import 'package:app/core/clients/api.dart';
import 'package:app/services/nutrition_plan.dart';

import 'common.dart';
import 'hydration.dart';

class _QuickBiteOption {
  const _QuickBiteOption({
    required this.label,
    required this.goodPick,
    required this.feedbackTitle,
    required this.feedbackBody,
    required this.wholeGrams,
    required this.carbsPer100g,
    required this.proteinPer100g,
    required this.fatPer100g,
    this.isDrink = false,
    this.isOther = false,
  });

  final String label;
  final bool goodPick;
  final String feedbackTitle;
  final String feedbackBody;
  final double wholeGrams;
  final double carbsPer100g;
  final double proteinPer100g;
  final double fatPer100g;
  final bool isDrink;
  final bool isOther;
}

const _quickBiteOptions = <_QuickBiteOption>[
  _QuickBiteOption(
    label: 'Banana',
    goodPick: true,
    feedbackTitle: 'Good pick',
    feedbackBody:
        'Quick, easy energy. Your recovery meal has been adjusted for it.',
    wholeGrams: 120,
    carbsPer100g: 22.8,
    proteinPer100g: 1.1,
    fatPer100g: 0.3,
  ),
  _QuickBiteOption(
    label: 'Dates',
    goodPick: true,
    feedbackTitle: 'Good pick',
    feedbackBody: 'Fast, light carbs during training. Your recovery meal has been adjusted for it.',
    wholeGrams: 50,
    carbsPer100g: 75.0,
    proteinPer100g: 1.8,
    fatPer100g: 0.2,
  ),
  _QuickBiteOption(
    label: 'Sports drink',
    goodPick: true,
    feedbackTitle: 'Good pick',
    feedbackBody: 'Easy carbs and fluid during a hard session. Your hydration plan has been adjusted.',
    wholeGrams: 500,
    carbsPer100g: 6.0,
    proteinPer100g: 0,
    fatPer100g: 0,
    isDrink: true,
  ),
  _QuickBiteOption(
    label: 'Short eats',
    goodPick: false,
    feedbackTitle: 'Better not right now',
    feedbackBody: 'Fried pastry sits heavy during a workout and slows digestion. A banana or dates is an easier pick now.',
    wholeGrams: 120,
    carbsPer100g: 32.0,
    proteinPer100g: 6.0,
    fatPer100g: 14.0,
  ),
  _QuickBiteOption(
    label: 'Kottu',
    goodPick: false,
    feedbackTitle: 'Better not right now',
    feedbackBody: 'Heavy, spicy meals take too long to digest mid-session. Save it for after training and have a banana now.',
    wholeGrams: 300,
    carbsPer100g: 24.0,
    proteinPer100g: 11.5,
    fatPer100g: 8.5,
  ),
  _QuickBiteOption(
    label: 'Energy drink',
    goodPick: false,
    feedbackTitle: 'Better not right now',
    feedbackBody: 'Energy drinks add caffeine and a lot of sugar on top of a hard session. Water or a sports drink is a better pick now.',
    wholeGrams: 250,
    carbsPer100g: 11.0,
    proteinPer100g: 0,
    fatPer100g: 0,
    isDrink: true,
  ),
  _QuickBiteOption(
    label: 'Other',
    goodPick: false,
    feedbackTitle: '',
    feedbackBody: '',
    wholeGrams: 150,
    carbsPer100g: 0,
    proteinPer100g: 0,
    fatPer100g: 0,
    isOther: true,
  ),
];

/// Intra-workout "What are you eating?" bottom sheet with instant Good Pick /
/// Better Not Right Now feedback.
Future<String?> openQuickBiteSheet(BuildContext context) async {
  final diary = DiaryScope.of(context);
  final otherCtrl = TextEditingController();
  var selectedIndex = 0;
  var portionIndex = 2; // 0 = A bite (0.25), 1 = Half (0.5), 2 = Whole (1.0)
  const portionLabels = ['A bite', 'Half', 'Whole'];
  const portionMultipliers = [0.25, 0.5, 1.0];

  final loggedLabel = await showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: AppColor.secondary,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) {
        final pick = _quickBiteOptions[selectedIndex];
        final factor = portionMultipliers[portionIndex];

        Future<void> logOption(_QuickBiteOption option, double mult) async {
          final nowIso = DateTime.now().toUtc().toIso8601String();
          final amount = (option.wholeGrams * mult).round();
          bool ok;
          if (option.isDrink) {
            ok = await save(
              ctx,
              () => diary.add('drinks', [
                {
                  'id': DateTime.now().microsecondsSinceEpoch.toString(),
                  'ml': amount.clamp(50, 1000),
                  'count': 1,
                  'type': option.label,
                  'time': nowIso,
                },
              ]),
            );
          } else {
            ok = await save(
              ctx,
              () => diary.add('foods', [
                {
                  'id': DateTime.now().microsecondsSinceEpoch.toString(),
                  'name': option.label,
                  'grams': amount.toDouble(),
                  'carbs': double.parse(
                    (amount * option.carbsPer100g / 100).toStringAsFixed(1),
                  ),
                  'protein': double.parse(
                    (amount * option.proteinPer100g / 100).toStringAsFixed(1),
                  ),
                  'fat': double.parse(
                    (amount * option.fatPer100g / 100).toStringAsFixed(1),
                  ),
                  'time': nowIso,
                },
              ]),
            );
          }
          if (ok && ctx.mounted) {
            Navigator.pop(ctx, option.label);
          }
        }

        Future<void> logCustom(String name, double mult) async {
          final nowIso = DateTime.now().toUtc().toIso8601String();
          final grams = (pick.wholeGrams * mult).round().toDouble();
          final ok = await save(
            ctx,
            () => diary.add('foods', [
              {
                'id': DateTime.now().microsecondsSinceEpoch.toString(),
                'name': name,
                'grams': grams,
                'time': nowIso,
              },
            ]),
          );
          if (ok && ctx.mounted) {
            Navigator.pop(ctx, name);
          }
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            MediaQuery.viewInsetsOf(ctx).bottom + 18,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'What are you eating?',
                        style: TextStyle(
                          fontFamily: 'Rubik',
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.1,
                  children: [
                    for (var i = 0; i < _quickBiteOptions.length; i++)
                      GestureDetector(
                        onTap: () => update(() => selectedIndex = i),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: selectedIndex == i
                                ? const Color(0xff102c46)
                                : AppColor.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selectedIndex == i
                                  ? AppColor.primary
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _quickBiteOptions[i].label,
                              style: const TextStyle(
                                fontFamily: 'Rubik',
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    hint('How much?'),
                    Row(
                      spacing: 8,
                      children: [
                        for (var i = 0; i < portionLabels.length; i++)
                          Expanded(
                            child: GestureDetector(
                              onTap: () => update(() => portionIndex = i),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: portionIndex == i
                                      ? const Color(0xff102c46)
                                      : AppColor.background,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: portionIndex == i
                                        ? AppColor.primary
                                        : Colors.transparent,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  portionLabels[i],
                                  style: const TextStyle(
                                    fontFamily: 'Rubik',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                if (pick.isOther) ...[
                  TextField(
                    controller: otherCtrl,
                    onChanged: (_) => update(() {}),
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.restaurant_rounded),
                      hintText: 'Type what you ate',
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: diary.saving || otherCtrl.text.trim().isEmpty
                          ? null
                          : () => logCustom(otherCtrl.text.trim(), factor),
                      child: const Text(
                        'Log it',
                        style: TextStyle(
                          fontFamily: 'Rubik',
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ] else if (pick.goodPick) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xff162e1f),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xff27ae60)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [
                        const Row(
                          spacing: 6,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              color: Color(0xff4cd97b),
                              size: 18,
                            ),
                            Text(
                              'Good pick',
                              style: TextStyle(
                                color: Color(0xff4cd97b),
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          pick.feedbackBody,
                          style: const TextStyle(fontSize: 13, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: diary.saving
                          ? null
                          : () => logOption(pick, factor),
                      child: const Text(
                        'Log it',
                        style: TextStyle(
                          fontFamily: 'Rubik',
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ] else
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xff332614),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xfff5a623)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: [
                        Row(
                          spacing: 6,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xfff5a623),
                              size: 18,
                            ),
                            Text(
                              pick.feedbackTitle,
                              style: const TextStyle(
                                color: Color(0xfff5a623),
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          pick.feedbackBody,
                          style: const TextStyle(fontSize: 13, height: 1.35),
                        ),
                        Row(
                          spacing: 8,
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColor.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: diary.saving
                                    ? null
                                    : () => logOption(
                                        _quickBiteOptions.first,
                                        1.0,
                                      ),
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Have a banana',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(
                                    color: Color(0xfff5a623),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: diary.saving
                                    ? null
                                    : () => logOption(pick, factor),
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'I already ate it',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
  otherCtrl.dispose();
  return loggedLabel;
}

/// Full-screen "Workout done!" summary matching the post-session mockup.
Future<void> openWorkoutDoneScreen(
  BuildContext context, {
  required Entry session,
  required String elapsedText,
  required int completedSets,
  required int totalSets,
  required String? lastSnack,
}) {
  return Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => _WorkoutDoneScreen(
        session: session,
        elapsedText: elapsedText,
        completedSets: completedSets,
        totalSets: totalSets,
        lastSnack: lastSnack,
      ),
    ),
  );
}

class _WorkoutDoneScreen extends StatefulWidget {
  const _WorkoutDoneScreen({
    required this.session,
    required this.elapsedText,
    required this.completedSets,
    required this.totalSets,
    required this.lastSnack,
  });

  final Entry session;
  final String elapsedText;
  final int completedSets;
  final int totalSets;
  final String? lastSnack;

  @override
  State<_WorkoutDoneScreen> createState() => _WorkoutDoneScreenState();
}

class _WorkoutDoneScreenState extends State<_WorkoutDoneScreen> {
  static const _effortLevels = <(String, String, int)>[
    ('20%', 'Easy', 2),
    ('40%', 'Steady', 4),
    ('60%', 'Hard', 6),
    ('80%', 'Very hard', 8),
    ('100%', 'All-out', 10),
  ];

  int _selectedRpe = 8;
  bool _submitting = false;
  Future<Map<String, dynamic>>? _planFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _planFuture ??= requestNutritionPlan(
      guidancePayload(DiaryScope.of(context)),
    );
  }

  String _dynamicRecoveryLine(AthleteDiary diary, Map<String, dynamic>? plan) {
    final afterTargets =
        ((plan?['phases']?['After']?['targets'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
    final afterProtein = afterTargets
        .where((t) => t['nutrient'] == 'protein')
        .firstOrNull;
    final afterCarbs = afterTargets
        .where((t) => t['nutrient'] == 'carbohydrates')
        .firstOrNull;
    final afterFluid = afterTargets
        .where((t) => t['nutrient'] == 'fluid')
        .firstOrNull;

    final weightKg = (diary.data['bodyWeightKg'] as num?)?.toDouble();
    final todayFoods = diary.today('foods');
    final loggedCarbs = todayFoods.fold<double>(
      0,
      (sum, e) => sum + ((e['carbs'] as num?)?.toDouble() ?? 0),
    );
    final loggedProtein = todayFoods.fold<double>(
      0,
      (sum, e) => sum + ((e['protein'] as num?)?.toDouble() ?? 0),
    );

    final remProtein = afterProtein != null
        ? ((afterProtein['remaining_amount'] as num?)?.toDouble() ?? 0)
        : ((weightKg != null ? (weightKg * 0.35).round().clamp(20, 45) : 30) -
                  loggedProtein)
              .clamp(0, 45)
              .toDouble();
    final remCarbs = afterCarbs != null
        ? ((afterCarbs['remaining_amount'] as num?)?.toDouble() ?? 0)
        : ((weightKg != null ? (weightKg * 0.8).round().clamp(40, 90) : 55) -
                  loggedCarbs)
              .clamp(0, 90)
              .toDouble();
    final remFluid = afterFluid != null
        ? ((afterFluid['remaining_amount'] as num?)?.round() ?? 0)
        : (2500 - diary.fluidMl).clamp(0, 1000);

    final parts = <String>[];
    if (remCarbs > 1) {
      final cups = (remCarbs / 45.0).clamp(0.5, 3.0);
      parts.add(
        '≈ ${cups.toStringAsFixed(1)} cups rice (${remCarbs.round()} g carbs)',
      );
    }
    if (remProtein > 1) {
      parts.add('${remProtein.round()} g protein');
    }
    if (remFluid > 0) {
      parts.add('${volume(remFluid)} water');
    }
    if (parts.isEmpty) {
      return 'Recovery food & fluid targets met · Rest 24–48 hrs before training this muscle group again.';
    }
    return '${parts.join(' + ')} · Rest 24–48 hrs before training this muscle group again.';
  }

  Future<void> _goToRecovery() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final diary = DiaryScope.of(context);
    final sessionId = widget.session['id']?.toString();
    if (sessionId != null) {
      try {
        final client = ApiClient();
        await client.put(
          '/athlete-diary/sessions/${Uri.encodeComponent(sessionId)}/effort',
          body: {'actualSessionRpe': _selectedRpe},
        );
        if (mounted) {
          await save(
            context,
            () => diary.change({
              'sessionEfforts': {
                ...?diary.data['sessionEfforts'] as Map?,
                sessionId: _selectedRpe,
              },
            }),
          );
        }
      } catch (_) {
        // Still allow smooth transition to Recovery even if effort sync fails offline.
      }
    }
    if (!mounted) return;
    Navigator.pop(context);
    context.go('/app/recovery');
  }

  @override
  Widget build(BuildContext context) {
    final diary = DiaryScope.of(context);
    final nextMealBy = DateTime.now().add(const Duration(minutes: 45));

    return Scaffold(
      backgroundColor: AppColor.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 12),
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xff1a3324),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Color(0xff4cd97b),
                        size: 38,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Workout done!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Rubik',
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.session['name']?.toString() ?? 'Strength session',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColor.fonts.secondary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 20),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.9,
                    children: [
                      _statTile('Time', widget.elapsedText),
                      _statTile(
                        'Sets',
                        '${widget.completedSets} / ${widget.totalSets}',
                      ),
                      _statTile('Water', volume(diary.fluidMl)),
                      _statTile('Snack', widget.lastSnack ?? 'None'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Panel([
                    const Text(
                      'How hard did it feel?',
                      style: TextStyle(
                        fontFamily: 'Rubik',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Row(
                      spacing: 6,
                      children: [
                        for (final level in _effortLevels)
                          Expanded(
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedRpe = level.$3),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: _selectedRpe == level.$3
                                      ? const Color(0xff102c46)
                                      : AppColor.background,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _selectedRpe == level.$3
                                        ? AppColor.primary
                                        : Colors.transparent,
                                    width: 1.6,
                                  ),
                                ),
                                child: Column(
                                  spacing: 3,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        level.$1,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        level.$2,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: AppColor.fonts.secondary,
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
                  ]),
                  const SizedBox(height: 14),
                  Panel([
                    FutureBuilder<Map<String, dynamic>>(
                      future: _planFuture,
                      initialData: (diary.data['backendPlan'] as Map?)
                          ?.cast<String, dynamic>(),
                      builder: (context, snapshot) => Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            color: AppColor.primary,
                            size: 22,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 4,
                              children: [
                                hint(
                                  'Up next · by ${clockText(context, nextMealBy)}',
                                ),
                                const Text(
                                  'Recovery meal',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                hint(
                                  _dynamicRecoveryLine(diary, snapshot.data),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ]),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _submitting ? null : _goToRecovery,
                  child: Text(
                    _submitting ? 'Saving...' : 'Go to Recovery',
                    style: const TextStyle(
                      fontFamily: 'Rubik',
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statTile(String label, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: AppColor.secondary,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 4,
      children: [
        hint(label),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              fontFamily: 'Rubik',
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}
