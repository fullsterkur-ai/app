import 'package:app/presentation/widgets/heading.dart';

import '../diary/common.dart';
import '../diary/hydration.dart';

class RecoveryScreen extends StatelessWidget {
  const RecoveryScreen({super.key});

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
    final fluidProgress = (diary.fluidMl / 2500).clamp(0.0, 1.0);

    return DiaryPage([
      PrimaryHeading(text: 'Recover'),

      // Recovery Nutrition Card
      Panel([
        const Text(
          'Take protein + carbs after training',
          style: TextStyle(
            fontFamily: 'Rubik',
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
          ),
        ),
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
                  side: const BorderSide(color: AppColor.primary, width: 1.4),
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

      // Post-Workout Hydration Card
      Panel([
        const Row(
          spacing: 8,
          children: [
            Icon(Icons.water_drop_rounded, color: AppColor.primary, size: 18),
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
                  child: const ColoredBox(color: AppColor.primary),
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
                '${volume(diary.fluidMl)} logged · Sip 500 ml steadily',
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

      // Next Session Plan Timeline Card
      Panel([
        const Row(
          spacing: 8,
          children: [
            Icon(Icons.calendar_today_rounded, color: Colors.white70, size: 16),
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
        _timelineItem('In 45 mins', 'Drink 500 ml water'),
        _timelineItem(
          '3 hrs before next workout',
          'Balanced carb + protein meal',
        ),
        _timelineItem('1 hr before next workout', 'Drink 500 ml water'),
      ]),
    ]);
  }

  Widget _timelineItem(String lead, String body) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 10,
    children: [
      Container(
        margin: const EdgeInsets.only(top: 5),
        width: 9,
        height: 9,
        decoration: const BoxDecoration(
          color: AppColor.primary,
          shape: BoxShape.circle,
        ),
      ),
      Expanded(
        child: RichText(
          text: TextSpan(
            style: const TextStyle(fontFamily: 'Rubik', fontSize: 13.5),
            children: [
              TextSpan(
                text: '$lead — ',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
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
