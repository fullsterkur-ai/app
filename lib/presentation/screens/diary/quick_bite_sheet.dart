// Intra-workout Quick Bite logging. Athletes pick a food or drink and log it
// with instant "good pick / better not" feedback; logging feeds the same
// nutrition-plan recalculation as the rest of the diary. Post-session effort
// (Actual RPE / Workout Done) is intentionally NOT part of this screen.
import 'package:app/presentation/screens/diary/widgets/callout.dart';
import 'package:app/presentation/screens/diary/widgets/selectable_tile.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/utils/notifications.dart';

import 'common.dart';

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
];

/// Intra-workout "What are you eating?" bottom sheet with instant Good Pick /
/// Better Not Right Now feedback.
Future<String?> openQuickBiteSheet(BuildContext context) {
  final diary = DiaryScope.of(context);
  var selectedIndex = 0;
  var portionIndex = 2; // 0 = A bite (0.25), 1 = Half (0.5), 2 = Whole (1.0)
  const portionLabels = ['A bite', 'Half', 'Whole'];
  const portionMultipliers = [0.25, 0.5, 1.0];

  return showAppBottomSheet<String>(
    context,
    child: StatefulBuilder(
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

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * .8,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Row(
                  children: [
                    Expanded(child: title('What are you eating?')),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.pop(ctx),
                      child: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColor.fonts.secondary,
                      ),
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
                      SelectableTile(
                        label: _quickBiteOptions[i].label,
                        selected: selectedIndex == i,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        onTap: () => update(() => selectedIndex = i),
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
                            child: SelectableTile(
                              label: portionLabels[i],
                              selected: portionIndex == i,
                              pill: true,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              onTap: () => update(() => portionIndex = i),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                if (pick.goodPick) ...[
                  Callout(
                    icon: Icons.check_circle_outline_rounded,
                    tone: CalloutTone.success,
                    title: pick.feedbackTitle,
                    body: pick.feedbackBody,
                  ),
                  Button(
                    text: 'Log it',
                    disabled: diary.saving,
                    onTap: () => logOption(pick, factor),
                  ),
                ] else
                  Callout(
                    icon: Icons.warning_amber_rounded,
                    tone: CalloutTone.warning,
                    title: pick.feedbackTitle,
                    body: pick.feedbackBody,
                    child: Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: Button(
                            text: 'Have a banana',
                            disabled: diary.saving,
                            onTap: () =>
                                logOption(_quickBiteOptions.first, 1.0),
                          ),
                        ),
                        Expanded(
                          child: Button(
                            text: 'I already ate it',
                            variant: ButtonVariant.secondary,
                            disabled: diary.saving,
                            onTap: () => logOption(pick, factor),
                          ),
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
}
