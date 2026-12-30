import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/clickable.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';

class NutritionCard extends StatelessWidget {
  const NutritionCard({
    super.key,
    required this.foods,
    required this.onTap,
    required this.onLog,
  });

  final int foods;
  final VoidCallback onTap;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    return Clickable(
      onTap: onTap,
      child: AppContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 12,
          children: [
            TertiaryHeading(text: 'Nutrition'),
            Text(
              foods == 0
                  ? 'Nothing logged yet'
                  : '$foods ${foods == 1 ? 'food' : 'foods'} logged',
            ),
            Button(
              text: 'Log a meal',
              variant: ButtonVariant.secondary,
              onTap: onLog,
            ),
          ],
        ),
      ),
    );
  }
}
