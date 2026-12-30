import 'package:app/presentation/screens/diary/environment.dart';
import 'package:app/presentation/screens/diary/food_history.dart';
import 'package:app/presentation/screens/diary/food_preferences.dart';
import 'package:app/presentation/screens/diary/hydration.dart';
import 'package:app/presentation/screens/diary/food_picker.dart';
import 'package:app/presentation/screens/diary/nutrition.dart';
import 'package:app/presentation/screens/diary/nutrition_preferences.dart';
import 'package:app/presentation/screens/diary/reminders.dart';
import 'package:app/presentation/screens/diary/sleep.dart';
import 'package:app/presentation/shells/diary/index.dart';
import 'package:app/presentation/shells/titled_screen/index.dart';
import 'package:go_router/go_router.dart';

/// Groups every route that needs the athlete diary under a single [DiaryHost],
/// the same way [appShellRoute] groups the tab screens under `AppShell`.
///
/// Wrapping once here means each diary feature route just provides its own
/// screen (and title) — no route repeats the `DiaryHost` wiring — and the diary
/// is loaded once for the whole section instead of per route. Because only
/// these routes sit under it, the rest of the app is untouched by diary
/// loading and stays usable offline.
final ShellRoute diaryShellRoute = ShellRoute(
  builder: (context, state, child) => DiaryHost(child: child),
  routes: [
    GoRoute(
      path: '/app/sleep',
      builder: (context, state) =>
          const TitledScreenShell(title: 'Sleep', child: SleepScreen()),
    ),
    GoRoute(
      path: '/app/hydration',
      builder: (context, state) =>
          const TitledScreenShell(title: 'Hydration', child: HydrationScreen()),
    ),
    GoRoute(
      path: '/app/sleep-history',
      builder: (context, state) => const TitledScreenShell(
        title: 'Sleep History',
        child: SleepScreen(history: true),
      ),
    ),
    GoRoute(
      path: '/app/food-preferences',
      builder: (context, state) => const TitledScreenShell(
        title: 'Food Preferences',
        child: FoodPreferencesScreen(),
      ),
    ),
    GoRoute(
      path: '/app/nutrition-preferences',
      builder: (context, state) => const TitledScreenShell(
        title: 'Nutrition Preferences',
        child: NutritionPreferencesScreen(),
      ),
    ),
    GoRoute(
      path: '/app/nutrition',
      builder: (context, state) =>
          const TitledScreenShell(title: 'Nutrition', child: NutritionScreen()),
    ),
    GoRoute(
      path: '/app/food-history',
      builder: (context, state) => const TitledScreenShell(
        title: 'Food History',
        child: FoodHistoryScreen(),
      ),
    ),
    GoRoute(
      path: '/app/recovery-nutrition',
      builder: (context, state) => const TitledScreenShell(
        title: 'Recovery Nutrition',
        child: NutritionScreen(initialPhase: 2),
      ),
    ),
    GoRoute(
      path: '/app/add-food',
      // The nutrient target cards push this route with the target they are
      // trying to fill; dropping `extra` would quietly turn a target-aware
      // picker into a blank one.
      builder: (context, state) => TitledScreenShell(
        title: 'Add Food',
        child: FoodPicker(requirement: state.extra as Map<String, dynamic>?),
      ),
    ),
    GoRoute(
      path: '/app/notifications',
      builder: (context, state) =>
          const TitledScreenShell(title: 'Reminders', child: Reminders()),
    ),
    GoRoute(
      path: '/app/environment',
      builder: (context, state) => const TitledScreenShell(
        title: 'Training Environment',
        child: EnvironmentScreen(),
      ),
    ),
  ],
);
