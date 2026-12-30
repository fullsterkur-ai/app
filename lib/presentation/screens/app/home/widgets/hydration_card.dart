import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/screens/diary/hydration.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/clickable.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';

/// Where the bar is full. A general daily amount, only used to draw the bar;
/// the athlete's own amounts come from the nutrition plan.
const _fullBarMl = 2500;

class HydrationCard extends StatelessWidget {
  const HydrationCard({super.key, required this.ml, required this.onTap});

  final int ml;
  final VoidCallback onTap;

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
            TertiaryHeading(text: 'Hydration'),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Positioned.fill(
                    child: ColoredBox(color: AppColor.background),
                  ),
                  Positioned.fill(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: (ml / _fullBarMl).clamp(0.0, 1.0),
                      child: const ColoredBox(color: AppColor.primary),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text('${volume(ml)} drank'),
                  ),
                ],
              ),
            ),
            Button(
              text: 'Log a drink',
              variant: ButtonVariant.secondary,
              onTap: onTap,
            ),
          ],
        ),
      ),
    );
  }
}
