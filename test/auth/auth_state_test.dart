import 'package:app/core/auth_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late FakeSecureStorage storage;
  late DateTime now;
  late AuthState auth;

  void startApp({String? savedToken}) {
    storage = FakeSecureStorage(savedToken);
    now = testNow;
    auth = AuthState(storage: storage, now: () => now);
  }

  tearDown(() {
    auth.dispose();
  });

  group('app start', () {
    test('valid saved token keeps the user logged in', () async {
      final token = makeToken();
      startApp(savedToken: token);

      expect(await auth.checkLogin(), true);
      expect(await auth.getToken(), token);
      expect(storage.token, token);
    });

    test('no saved token means not logged in', () async {
      startApp(savedToken: null);

      expect(await auth.checkLogin(), false);
      expect(await auth.getToken(), null);
    });

    test('expired token is removed', () async {
      startApp(savedToken: makeToken(validFor: const Duration(minutes: -1)));

      expect(await auth.checkLogin(), false);
      expect(storage.token, null);
    });

    test('token that is not a jwt is removed', () async {
      startApp(savedToken: 'not-a-jwt');

      expect(await auth.checkLogin(), false);
      expect(storage.token, null);
    });

    test('token with a broken payload is removed', () async {
      startApp(savedToken: 'a.%%%.c');

      expect(await auth.checkLogin(), false);
      expect(storage.token, null);
    });

    test('token without an id claim is removed', () async {
      startApp(savedToken: makeTokenWithoutId());

      expect(await auth.checkLogin(), false);
      expect(storage.token, null);
    });
  });

  group('token expiry', () {
    testWidgets('user is logged out when the token expires', (tester) async {
      startApp(savedToken: makeToken(validFor: const Duration(minutes: 1)));
      expect(await auth.checkLogin(), true);

      await tester.pump(const Duration(seconds: 61));

      expect(auth.isLoggedIn, false);
      expect(storage.token, null);
    });

    test('token is checked again when the app is resumed', () async {
      startApp(savedToken: makeToken(validFor: const Duration(minutes: 1)));
      expect(await auth.checkLogin(), true);

      now = now.add(const Duration(hours: 2));
      auth.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await pumpEventQueue();

      expect(auth.isLoggedIn, false);
      expect(storage.token, null);
    });

    test('expired token is not given to api requests', () async {
      startApp(savedToken: makeToken(validFor: const Duration(minutes: 1)));
      expect(await auth.checkLogin(), true);

      now = now.add(const Duration(minutes: 2));

      expect(await auth.getToken(), null);
      expect(auth.isLoggedIn, false);
    });
  });

  group('login and logout', () {
    test('login with a valid token saves it', () async {
      startApp();
      final token = makeToken();

      expect(await auth.saveLogin(token), true);
      expect(auth.isLoggedIn, true);
      expect(storage.token, token);
    });

    test('login with an invalid token is not saved', () async {
      startApp();

      expect(await auth.saveLogin('not-a-jwt'), false);
      expect(auth.isLoggedIn, false);
      expect(storage.token, null);
    });

    test('logout removes the token and tells listeners once', () async {
      startApp(savedToken: makeToken());
      await auth.checkLogin();
      var calls = 0;
      auth.addListener(() => calls++);

      await auth.logout();
      await auth.logout();

      expect(auth.isLoggedIn, false);
      expect(storage.token, null);
      expect(calls, 1);
    });
  });

  group('token rejected by the server', () {
    test('rejected current token logs the user out', () async {
      final token = makeToken();
      startApp(savedToken: token);
      await auth.checkLogin();

      await auth.tokenRejected(token);

      expect(auth.isLoggedIn, false);
      expect(storage.token, null);
    });

    test('rejected old token does not log out a new login', () async {
      final oldToken = makeToken(id: 'old');
      startApp(savedToken: oldToken);
      await auth.checkLogin();
      final newToken = makeToken(id: 'new');
      await auth.saveLogin(newToken);

      await auth.tokenRejected(oldToken);

      expect(auth.isLoggedIn, true);
      expect(storage.token, newToken);
    });
  });
}
