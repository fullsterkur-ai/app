import 'package:app/core/clients/secure_storage.dart';
import 'package:app/core/navigation/app_shell_route.dart';
import 'package:app/presentation/screens/components/index.dart';
import 'package:app/presentation/screens/loading/index.dart';
import 'package:app/presentation/screens/settings/index.dart';
import 'package:app/presentation/screens/settings/language.dart';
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
      path: '/settings',
      builder: (context, state) =>
          TitledScreenShell(child: SettingsScreen(), title: 'Settings'),
      routes: [
        GoRoute(
          path: 'language',
          builder: (context, state) => TitledScreenShell(
            child: LanguageSettingsScreen(),
            title: 'Language Settings',
          ),
        ),
      ],
    ),
    appShellRoute,
  ],
);
