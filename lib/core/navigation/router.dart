import 'package:app/core/auth_state.dart';
import 'package:app/core/navigation/app_shell_route.dart';
import 'package:app/presentation/screens/analysis/index.dart';
import 'package:app/core/navigation/diary_shell_route.dart';
import 'package:app/presentation/screens/app/gallery/index.dart';
import 'package:app/presentation/screens/app/gallery/view.dart';
import 'package:app/presentation/screens/app/training/create_program_scratch.dart';
import 'package:app/presentation/screens/components/index.dart';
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

// pages that can be opened without logging in
const publicRoutes = ['/loading', '/signup', '/signin'];

/// Sends users who are not logged in to the sign in page.
/// Public pages are never redirected, so this can not loop.
Future<String?> authRedirect(AuthState auth, String location) async {
  if (publicRoutes.contains(location)) return null;

  final loggedIn = await auth.checkLogin();
  if (!loggedIn) return '/signin';
  return null;
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/loading',
  // run the redirect again when the user is logged out
  refreshListenable: AuthState.instance,
  redirect: (context, state) =>
      authRedirect(AuthState.instance, state.matchedLocation),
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
    GoRoute(
      path: '/app/gallery',
      builder: ((context, state) =>
          const TitledScreenShell(title: 'Gallery', child: GalleryScreen())),
    ),
    GoRoute(
      path: '/app/gallery/view',
      builder: ((context, state) =>
          const TitledScreenShell(title: 'View', child: GalleryViewScreen())),
    ),
    GoRoute(
      path: '/app/train/analysis',
      builder: ((context, state) => const TitledScreenShell(
        title: 'Lift analysis',
        child: LiftAnalysisScreen(),
      )),
    ),
    GoRoute(
      path: '/app/training/program/scratch/create',
      builder: ((context, state) => const TitledScreenShell(
        title: 'Create program',
        child: CreateProgramScratchScreen(),
      )),
    ),
    appShellRoute,
    diaryShellRoute,
  ],
);
