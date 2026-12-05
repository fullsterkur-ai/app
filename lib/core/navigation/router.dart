import 'package:app/core/clients/secure_storage.dart';
import 'package:app/core/navigation/app_shell_route.dart';
import 'package:app/presentation/screens/components/index.dart';
import 'package:app/presentation/screens/diary/hydration.dart';
import 'package:app/presentation/screens/diary/nutrition.dart';
import 'package:app/presentation/screens/diary/preferences.dart';
import 'package:app/presentation/screens/diary/reminders.dart';
import 'package:app/presentation/screens/diary/sleep.dart';
import 'package:app/presentation/screens/loading/index.dart';
import 'package:app/presentation/screens/settings/account.dart';
import 'package:app/presentation/screens/settings/faq.dart';
import 'package:app/presentation/screens/settings/goals.dart';
import 'package:app/presentation/screens/settings/index.dart';
import 'package:app/presentation/screens/settings/language.dart';
import 'package:app/presentation/screens/settings/measurements.dart';
import 'package:app/presentation/screens/settings/password.dart';
import 'package:app/presentation/screens/settings/plates.dart';
import 'package:app/presentation/screens/settings/privacy_policy.dart';
import 'package:app/presentation/screens/settings/terms.dart';
import 'package:app/presentation/screens/signin/index.dart';
import 'package:app/presentation/screens/signup/index.dart';
import 'package:app/presentation/shells/titled_screen/index.dart';
import 'package:go_router/go_router.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/loading',
  redirect: (context, state) async {
    final location = state.matchedLocation;
    if (location == '/loading' ||
        location == '/signup' ||
        location == '/signin') {
      return null;
    }
    String? token;
    try {
      token = await SecureStorage.instance.getToken();
    } catch (_) {
      token = null;
    }
    if (token == null) {
      return '/signup';
    }
    return null;
  },
  routes: <RouteBase>[
    GoRoute(
      path: '/loading',
      builder: (context, state) => const LoadingScreen(),
    ),
    GoRoute(
      path: '/components',
      builder: (context, state) => ComponentsScreen(),
    ),
    GoRoute(path: '/signup', builder: (context, state) => SignupScreen()),
    GoRoute(path: '/signin', builder: (context, state) => SigninScreen()),
    GoRoute(
      path: '/settings',
      builder: (context, state) =>
          const TitledScreenShell(title: 'Settings', child: SettingsScreen()),
      routes: [
        GoRoute(
          path: 'account',
          builder: (context, state) => const TitledScreenShell(
            title: 'Account settings',
            child: AccountSettingsScreen(),
          ),
        ),
        GoRoute(
          path: 'account/password',
          builder: (context, state) => const TitledScreenShell(
            title: 'Change password',
            child: AccountPasswordSettingScreen(),
          ),
        ),
        GoRoute(
          path: 'language',
          builder: (context, state) => const TitledScreenShell(
            title: 'Language Settings',
            child: LanguageSettingsScreen(),
          ),
        ),
        GoRoute(
          path: 'measurements',
          builder: (context, state) => const TitledScreenShell(
            title: 'Measurement Preferences',
            child: MeasurementsSettingsScreen(),
          ),
        ),
        GoRoute(
          path: 'goals',
          builder: (context, state) => const TitledScreenShell(
            title: 'Goals and Experience',
            child: GoalsSettingsScreen(),
          ),
        ),
        GoRoute(
          path: 'terms',
          builder: (context, state) => const TitledScreenShell(
            title: 'Terms and Conditions',
            child: TermsScreen(),
          ),
        ),
        GoRoute(
          path: 'faq',
          builder: (context, state) =>
              const TitledScreenShell(title: 'FAQ', child: FAQScreen()),
        ),
        GoRoute(
          path: 'privacy-policy',
          builder: (context, state) => const TitledScreenShell(
            title: 'Privacy Policy',
            child: PrivacyPolicyScreen(),
          ),
        ),
        GoRoute(
          path: 'plates',
          builder: (context, state) => const TitledScreenShell(
            title: 'Smallest Weight Plate',
            child: PlateScreen(),
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/app/nutrition',
      builder: (context, state) =>
          const TitledScreenShell(title: 'Nutrition', child: NutritionScreen()),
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
      builder: (context, state) =>
          const TitledScreenShell(title: 'Add Food', child: FoodPicker()),
    ),
    GoRoute(
      path: '/app/food-history',
      builder: (context, state) => const TitledScreenShell(
        title: 'Food History',
        child: NutritionScreen(history: true),
      ),
    ),
    GoRoute(
      path: '/app/hydration',
      builder: (context, state) =>
          const TitledScreenShell(title: 'Hydration', child: HydrationScreen()),
    ),
    GoRoute(
      path: '/app/sleep',
      builder: (context, state) =>
          const TitledScreenShell(title: 'Sleep', child: SleepScreen()),
    ),
    GoRoute(
      path: '/app/sleep-history',
      builder: (context, state) => const TitledScreenShell(
        title: 'Sleep History',
        child: SleepScreen(history: true),
      ),
    ),
    GoRoute(
      path: '/app/notifications',
      builder: (context, state) =>
          const TitledScreenShell(title: 'Notifications', child: Reminders()),
    ),
    GoRoute(
      path: '/app/training-preferences',
      builder: (context, state) => const TitledScreenShell(
        title: 'Training Preferences',
        child: PreferenceScreen('training-preferences'),
      ),
    ),
    GoRoute(
      path: '/app/training-environment',
      builder: (context, state) => const TitledScreenShell(
        title: 'Training Environment',
        child: PreferenceScreen('training-environment'),
      ),
    ),
    GoRoute(
      path: '/app/training-location',
      builder: (context, state) => const TitledScreenShell(
        title: 'Training Location',
        child: PreferenceScreen('training-location'),
      ),
    ),
    GoRoute(
      path: '/app/food-preferences',
      builder: (context, state) => const TitledScreenShell(
        title: 'Food Preferences',
        child: PreferenceScreen('food-preferences'),
      ),
    ),
    GoRoute(
      path: '/app/nutrition-preferences',
      builder: (context, state) => const TitledScreenShell(
        title: 'Nutrition Preferences',
        child: PreferenceScreen('nutrition-preferences'),
      ),
    ),
    GoRoute(
      path: '/app/reminder-settings',
      builder: (context, state) => const TitledScreenShell(
        title: 'Notifications',
        child: PreferenceScreen('reminder-settings'),
      ),
    ),
    appShellRoute,
  ],
);
