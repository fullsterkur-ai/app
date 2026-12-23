import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';
import 'package:app/utils/notifications.dart';
import 'package:toastification/toastification.dart';
import 'package:go_router/go_router.dart';

class TrainingScreen extends StatelessWidget {
  const TrainingScreen({super.key, this.schedule});
  final Map<String, dynamic>? schedule;

  void _showComingSoon(BuildContext context, String feature) {
    showNotification(
      context,
      title: '$feature will be available soon.',
      type: ToastificationType.info,
    );
  }

  void _showCreateProgramOptions(BuildContext context) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Create programme options',
      barrierColor: const Color(0x80000000),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: AppContainer(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SecondaryHeading(text: 'Create a programme'),
                      const SizedBox(height: 8),
                      Text(
                        'Choose how you want to create your training programme.',
                        style: TextStyle(
                          color: AppColor.fonts.secondary,
                          fontSize: AppFont.normal,
                        ),
                      ),
                      const SizedBox(height: 20),

                      Button(
                        text: 'Create manually',
                        variant: ButtonVariant.secondary,
                        onTap: () => _showComingSoon(context, 'manual program'),
                      ),
                      const SizedBox(height: 12),

                      Button(
                        text: 'Generate with AI',
                        variant: ButtonVariant.primary,
                        onTap: () {
                          Navigator.of(dialogContext).pop();
                          context.pushNamed('create-program');
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final weeks = _mapList(schedule?['weeks']);
    final firstWeek = weeks.isNotEmpty ? weeks.first : null;
    final sessions = _mapList(firstWeek?['sessions']);
    final todaySession = sessions.isNotEmpty ? sessions.first : null;
    final weekNumber = firstWeek?['week'] ?? 1;
    final dayNumber = todaySession?['day'] ?? 1;

    return ColoredBox(
      color: AppColor.background,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SecondaryHeading(text: "Today's Training"),
          const SizedBox(height: 20),

          if (todaySession == null) ...[
            const AppContainer(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'You do not have an active training programme yet.',
                ),
              ),
            ),
            const SizedBox(height: 14),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SecondaryHeading(text: 'Training Session'),
                Text(
                  'Week $weekNumber • Day $dayNumber',
                  style: TextStyle(
                    color: AppColor.fonts.secondary,
                    fontSize: AppFont.normal,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            AppContainer(child: _TodayWorkoutPreview(session: todaySession)),

            const SizedBox(height: 14),

            Button(
              text: 'Start training',
              variant: ButtonVariant.primary,
              onTap: () {
                context.pushNamed(
                  'workout-execution',
                  extra: {
                    'schedule': schedule,
                    'session': todaySession,
                    'week_number': weekNumber,
                    'day_number': dayNumber,
                  },
                );
              },
            ),
          ],

          const SizedBox(height: 26),

          SecondaryHeading(text: 'Quick actions'),
          const SizedBox(height: 12),

          Button(
            text: 'New empty workout',
            variant: ButtonVariant.secondary,
            /*onTap: () {
              context.pushNamed('new-workout');
            },*/
            onTap: () => _showComingSoon(context, 'empty-workout'),
          ),

          const SizedBox(height: 12),

          Button(
            text: 'Create program',
            variant: ButtonVariant.secondary,
            onTap: () {
              _showCreateProgramOptions(context);
            },
          ),

          const SizedBox(height: 12),

          Button(
            text: 'Explore programs',
            variant: ButtonVariant.secondary,
            onTap: () {
              context.pushNamed('explore-programs');
            },
          ),

          const SizedBox(height: 12),

          Button(
            text: 'Training history',
            variant: ButtonVariant.secondary,
            /*onTap: () {
              context.pushNamed('training-history');
            },*/
            onTap: () => _showComingSoon(context, 'training-history'),
          ),
        ],
      ),
    );
  }
}

List<Map<String, dynamic>> _mapList(dynamic value) {
  if (value is! List) return [];

  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

class _TodayWorkoutPreview extends StatelessWidget {
  const _TodayWorkoutPreview({required this.session});

  final Map<String, dynamic> session;

  @override
  Widget build(BuildContext context) {
    final exercises = _mapList(session['exercises']);

    if (exercises.isEmpty) {
      return Text(
        'No exercises available for this session.',
        style: TextStyle(
          color: AppColor.fonts.secondary,
          fontSize: AppFont.normal,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${exercises.length} exercises scheduled',
          style: TextStyle(
            color: AppColor.fonts.secondary,
            fontSize: AppFont.normal,
          ),
        ),
        const SizedBox(height: 10),

        ...exercises.map((exercise) {
          final name = exercise['exercise_name'] ?? 'Exercise';
          final sets = exercise['sets'] ?? '-';
          final reps = exercise['reps'] ?? '-';

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    name.toString(),
                    style: TextStyle(
                      color: AppColor.fonts.primary,
                      fontSize: AppFont.normal,
                    ),
                  ),
                ),
                Text(
                  '$sets × $reps',
                  style: TextStyle(
                    color: AppColor.fonts.primary,
                    fontSize: AppFont.normal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
