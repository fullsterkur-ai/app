import 'dart:ui';

import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/screens/onboarding/widgets/preferences.dart';
import 'package:app/presentation/screens/onboarding/widgets/training.dart';
import 'package:app/presentation/screens/onboarding/widgets/user_details.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<StatefulWidget> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final horizontalPadding = width > 600 ? width * 0.25 : 20.0;

    return SafeArea(
      child: Padding(
        padding: EdgeInsetsGeometry.symmetric(
          vertical: 40,
          horizontal: horizontalPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            PrimaryHeading(text: 'Welcome to Fullsterkur.AI'),
            Text(
              'Let\'s get started',
              style: TextStyle(color: AppColor.fonts.secondary),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned(
                    top: 10,
                    left: 0,
                    right: 0,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        final page = _controller.hasClients
                            ? _controller.page ?? 0.0
                            : 0.0;

                        return Row(
                          spacing: 4,
                          children: List.generate(3, (i) {
                            final distance = (page - i)
                                .abs()
                                .clamp(0.0, 1.0)
                                .toDouble();

                            final weight = lerpDouble(1.2, 1, distance)!;

                            return Expanded(
                              flex: (weight * 1000).round(),
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                height: 6,
                                decoration: BoxDecoration(
                                  color: distance < 0.5
                                      ? AppColor.primary
                                      : AppColor.secondary,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    ),
                  ),
                  ChangeNotifierProvider(
                    create: (_) => ValueNotifier<Map<String, dynamic>>({}),
                    child: Padding(
                      padding: const EdgeInsetsGeometry.only(top: 30),
                      child: PageView(
                        controller: _controller,
                        scrollDirection: Axis.horizontal,
                        children: [
                          Padding(
                            padding: EdgeInsetsGeometry.symmetric(
                              horizontal: 6,
                            ),
                            child: OnboardingPreferences(
                              pageController: _controller,
                            ),
                          ),
                          Padding(
                            padding: EdgeInsetsGeometry.symmetric(
                              horizontal: 6,
                            ),
                            child: OnboardingUserDetails(
                              pageController: _controller,
                            ),
                          ),
                          Padding(
                            padding: EdgeInsetsGeometry.symmetric(
                              horizontal: 6,
                            ),
                            child: OnboardingTraining(
                              pageController: _controller,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
