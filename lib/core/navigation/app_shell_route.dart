import 'package:app/presentation/screens/app/index.dart';
import 'package:app/presentation/screens/app/profile.dart';
import 'package:app/presentation/screens/app/recovery.dart';
import 'package:app/presentation/screens/app/training.dart';
import 'package:app/presentation/shells/app/index.dart';
import 'package:app/presentation/screens/training/screens/add_program_screen.dart';
import 'package:app/presentation/screens/training/screens/explore_programs_screen.dart';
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
              path: 'explore-programs',
              name: 'explore-programs',
              builder: (context, state) => const ExploreProgramsScreen(),
            ),
            GoRoute(
              path: 'add-program',
              name: 'add-program',
              builder: (context, state) => const AddProgramScreen(),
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
