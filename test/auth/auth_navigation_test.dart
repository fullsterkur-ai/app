import 'package:app/core/auth_state.dart';
import 'package:app/core/navigation/router.dart';
import 'package:app/presentation/screens/loading/index.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'fakes.dart';

// Router with the real auth redirect but simple pages, so the test does not
// need the BFF.
GoRouter makeRouter(AuthState auth, String startPage) {
  return GoRouter(
    initialLocation: startPage,
    refreshListenable: auth,
    redirect: (context, state) => authRedirect(auth, state.matchedLocation),
    routes: [
      GoRoute(path: '/loading', builder: (context, state) => LoadingScreen()),
      GoRoute(
        path: '/signin',
        builder: (context, state) => const Text('signin page'),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const Text('signup page'),
      ),
      GoRoute(
        path: '/app',
        builder: (context, state) => const Text('home page'),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const Text('settings page'),
      ),
    ],
  );
}

Future<void> openApp(WidgetTester tester, AuthState auth, GoRouter router) {
  return tester.pumpWidget(
    ChangeNotifierProvider<AuthState>.value(
      value: auth,
      child: WidgetsApp.router(
        color: const Color(0xFF000000),
        routerConfig: router,
      ),
    ),
  );
}

AuthState makeAuth({String? savedToken}) {
  return AuthState(storage: FakeSecureStorage(savedToken), now: () => testNow);
}

void main() {
  group('authRedirect', () {
    test('public pages are never redirected', () async {
      final auth = makeAuth();

      expect(await authRedirect(auth, '/loading'), null);
      expect(await authRedirect(auth, '/signin'), null);
      expect(await authRedirect(auth, '/signup'), null);
    });

    test('logged out user is sent to sign in', () async {
      expect(await authRedirect(makeAuth(), '/app'), '/signin');
    });

    test('user with an expired token is sent to sign in', () async {
      final expired = makeToken(validFor: const Duration(minutes: -1));
      final auth = makeAuth(savedToken: expired);

      expect(await authRedirect(auth, '/settings'), '/signin');
    });

    test('logged in user can open protected pages', () async {
      final auth = makeAuth(savedToken: makeToken());

      expect(await authRedirect(auth, '/app'), null);
    });
  });

  testWidgets('opening a protected page while logged out shows sign in', (
    tester,
  ) async {
    final auth = makeAuth();
    await openApp(tester, auth, makeRouter(auth, '/settings'));
    await tester.pumpAndSettle();

    expect(find.text('signin page'), findsOneWidget);
  });

  testWidgets('rejected token on a protected page goes to sign in once', (
    tester,
  ) async {
    final token = makeToken();
    final auth = makeAuth(savedToken: token);
    final router = makeRouter(auth, '/app');
    await openApp(tester, auth, router);
    await tester.pumpAndSettle();
    expect(find.text('home page'), findsOneWidget);

    await auth.tokenRejected(token);
    await tester.pumpAndSettle(); // would throw if the redirect looped

    expect(find.text('signin page'), findsOneWidget);
    expect(router.state.matchedLocation, '/signin');
  });

  group('loading screen', () {
    testWidgets('goes to home when logged in', (tester) async {
      final auth = makeAuth(savedToken: makeToken());
      await openApp(tester, auth, makeRouter(auth, '/loading'));
      await tester.pump(); // show the loading screen
      expect(find.byType(LoadingScreen), findsOneWidget);

      await tester.pump(const Duration(seconds: 1)); // splash delay
      await tester.pumpAndSettle();

      expect(find.text('home page'), findsOneWidget);
      auth.dispose(); // stop the token expiry timer
    });

    testWidgets('goes to sign in when logged out', (tester) async {
      final auth = makeAuth();
      await openApp(tester, auth, makeRouter(auth, '/loading'));
      await tester.pump(); // show the loading screen
      expect(find.byType(LoadingScreen), findsOneWidget);

      await tester.pump(const Duration(seconds: 1)); // splash delay
      await tester.pumpAndSettle();

      expect(find.text('signin page'), findsOneWidget);
    });
  });
}
