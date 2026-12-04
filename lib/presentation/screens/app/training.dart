import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/training/screens/create_program_screen.dart';
import 'package:app/presentation/training/screens/explore_programs_screen.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/widgets.dart';
import 'package:app/presentation/training/screens/training_history_screen.dart';
import 'package:app/presentation/training/screens/new_empty_workout.dart';

class TrainingScreen extends StatelessWidget {
  const TrainingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColor.background,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SecondaryHeading(text: "Today's Training"),
          SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SecondaryHeading(text: 'PPL training'),
              Text(
                'Week 4 • Day 2',
                style: TextStyle(
                  color: AppColor.fonts.secondary,
                  fontSize: AppFont.normal,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          const AppContainer(child: _TodayWorkoutPreview()),
          const SizedBox(height: 14),

          Button(
            text: 'Start training',
            variant: ButtonVariant.primary,
            onTap: () => _showNotConnected(context, 'Workout execution'),
          ),

          SizedBox(height: 26),
          SecondaryHeading(text: 'Quick actions'),
          SizedBox(height: 12),

          Button(
            text: 'New empty workout',
            variant: ButtonVariant.secondary,
            onTap: () => Navigator.of(context).push(
              PageRouteBuilder<void>(
                pageBuilder: (_, __, ___) => const NewEmptyWorkoutScreen(),
              ),
            ),
          ),
          const SizedBox(height: 10),

          Button(
            text: 'Create program',
            variant: ButtonVariant.secondary,
            onTap: () {
              Navigator.of(context).push(
                PageRouteBuilder<void>(
                  pageBuilder: (_, __, ___) => const CreateProgramScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 10),

          Button(
            text: 'Explore programs',
            variant: ButtonVariant.secondary,
            onTap: () {
              Navigator.of(context).push(
                PageRouteBuilder<void>(
                  pageBuilder: (_, __, ___) => const ExploreProgramsScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 10),

          Button(
            text: 'Training history',
            variant: ButtonVariant.secondary,
            onTap: () {
              Navigator.of(context).push(
                PageRouteBuilder<void>(
                  pageBuilder: (_, __, ___) => const TrainingHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  static void _showNotConnected(BuildContext context, String feature) {
    showNotification(
      context,
      title: '$feature will be connected in a later step.',
    );
  }
}

class _TodayWorkoutPreview extends StatelessWidget {
  const _TodayWorkoutPreview();

  static const exercises = [
    ('Deadlifts', '200 kg'),
    ('Deadlifts (paused)', '130 kg'),
    ('Bent-over Row', '100 kg'),
    ('Back Extensions', '40 kg'),
    ('Bicep Curls (Dumbbell)', '25 kg'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: exercises.asMap().entries.map((entry) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  entry.value.$1,
                  style: TextStyle(
                    color: AppColor.fonts.primary,
                    fontSize: AppFont.normal,
                  ),
                ),
              ),
              Text(
                entry.value.$2,
                style: TextStyle(
                  color: AppColor.fonts.primary,
                  fontSize: AppFont.normal,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
