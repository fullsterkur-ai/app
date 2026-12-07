import 'package:app/core/clients/secure_storage.dart';
import 'package:app/core/navigation/app_shell_route.dart';
import 'package:app/presentation/screens/components/index.dart';
import 'package:app/presentation/screens/diary/diary_shell.dart';
import 'package:app/presentation/screens/diary/food_preferences.dart';
import 'package:app/presentation/screens/diary/sleep.dart';
import 'package:app/presentation/screens/loading/index.dart';
import 'package:app/presentation/screens/onboarding/index.dart';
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
    final token = await SecureStorage.instance.getToken();
    final hasLoggedIn = token != null;

    if (!hasLoggedIn &&
        !(location == '/loading' ||
            location == '/signup' ||
            location == '/signin')) {
      return '/signup';
    }
    return null;
  },
  routes: <RouteBase>[
    GoRoute(path: '/loading', builder: (context, state) => LoadingScreen()),
    GoRoute(
      path: '/components',
      builder: (context, state) => ComponentsScreen(),
    ),
    GoRoute(path: '/signup', builder: (context, state) => SignupScreen()),
    GoRoute(path: '/signin', builder: (context, state) => SigninScreen()),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => OnboardingScreen(),
    ),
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
    appShellRoute,
    GoRoute(
      path: '/app/sleep',
      builder: (context, state) => const TitledScreenShell(
        title: 'Sleep',
        child: DiaryHost(child: SleepScreen()),
      ),
    ),
    GoRoute(
      path: '/app/sleep-history',
      builder: (context, state) => const TitledScreenShell(
        title: 'Sleep History',
        child: DiaryHost(child: SleepScreen(history: true)),
      ),
    ),
    GoRoute(
      path: '/app/food-preferences',
      builder: (context, state) => const TitledScreenShell(
        title: 'Food Preferences',
        child: DiaryHost(child: FoodPreferencesScreen()),
      ),
    ),
  ],
);
