import 'package:app/presentation/screens/app/index.dart';
import 'package:app/presentation/screens/app/profile.dart';
import 'package:app/presentation/screens/app/recovery.dart';
import 'package:app/presentation/screens/app/training.dart';
import 'package:app/presentation/shells/app/index.dart';
import 'package:app/presentation/screens/training/screens/create_program_screen.dart';
import 'package:app/presentation/screens/training/screens/generated_schedule_screen.dart';
import 'package:app/presentation/screens/training/screens/workout_execution_screen.dart';
import 'package:app/presentation/screens/training/screens/my_programmes_screen.dart';
import 'package:app/presentation/screens/training/screens/training_history_screen.dart';
import 'package:app/presentation/screens/training/screens/empty_workout_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

final _shellNavigatorKey = GlobalKey<NavigatorState>();

final ShellRoute appShellRoute = ShellRoute(
  navigatorKey: _shellNavigatorKey,
  builder: (context, state, child) => AppShell(child: child),
  routes: [
    GoRoute(
      path: '/app',
      pageBuilder: (context, state) => NoTransitionPage(child: HomeScreen()),
      routes: [
        GoRoute(
          path: 'train',
          name: 'training',
          pageBuilder: (context, state) {
            final extra = state.extra;

            final schedule = extra is Map
                ? Map<String, dynamic>.from(extra)
                : null;

            return NoTransitionPage(child: TrainingScreen(schedule: schedule));
          },
          routes: [
            GoRoute(
              path: 'create-program',
              name: 'create-program',
              builder: (context, state) => const CreateProgramScreen(),
            ),
            GoRoute(
              path: 'generated-schedule',
              name: 'generated-schedule',
              builder: (context, state) {
                final extra = state.extra as Map<String, dynamic>;

                return GeneratedScheduleScreen(
                  schedule: Map<String, dynamic>.from(extra['schedule']),
                );
              },
            ),
            GoRoute(
              path: '/empty-workout',
              name: 'empty-workout',
              builder: (context, state) => const EmptyWorkoutScreen(),
            ),
            GoRoute(
              path: 'my-programmes',
              name: 'my-programmes',
              builder: (context, state) => const MyProgrammesScreen(),
            ),
            GoRoute(
              path: 'workout-execution',
              name: 'workout-execution',
              builder: (context, state) {
                final extra = state.extra as Map<String, dynamic>;

                return WorkoutExecutionScreen(
                  schedule: Map<String, dynamic>.from(extra['schedule']),
                  session: Map<String, dynamic>.from(extra['session']),
                  weekNumber: extra['week_number'] as int,
                  dayNumber: extra['day_number'] as int,
                );
              },
            ),
            GoRoute(
              path: 'history',
              name: 'training-history',
              builder: (context, state) => const TrainingHistoryScreen(),
            ),
          ],
        ),
        GoRoute(
          path: 'recovery',
          pageBuilder: (context, state) =>
              NoTransitionPage(child: RecoveryScreen()),
        ),
        GoRoute(
          path: 'profile',
          pageBuilder: (context, state) =>
              NoTransitionPage(child: ProfileScreen()),
        ),
      ],
    ),
  ],
);
