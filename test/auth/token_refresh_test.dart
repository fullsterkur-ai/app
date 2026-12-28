import 'dart:convert';

import 'package:app/core/auth_state.dart';
import 'package:app/core/clients/api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fakes.dart';

void main() {
  final expiredToken = makeToken(validFor: const Duration(minutes: -1));
  final validToken = makeToken();
  final newToken = makeToken(validFor: const Duration(minutes: 59));

  late FakeSecureStorage storage;
  late AuthState auth;
  late ApiClient api;
  late List<http.Request> requests;

  // what the fake BFF does
  late Set<String> acceptedTokens;
  late int refreshStatus;
  late bool offline;

  List<http.Request> sentTo(String path) =>
      requests.where((request) => request.url.path == path).toList();

  void startApp({String? token, String? refreshToken = 'refresh1'}) {
    final bff = MockClient((request) async {
      requests.add(request);
      if (offline) throw http.ClientException('no internet');

      if (request.url.path == '/auth/refresh') {
        final body = {'token': newToken, 'refreshToken': 'refresh2'};
        return http.Response(jsonEncode({'body': body}), refreshStatus);
      }
      if (request.url.path == '/auth/logout') {
        return http.Response('{"body":"OK"}', 200);
      }
      final sent = request.headers['Authorization']?.split(' ').last;
      return http.Response(
        '{"body":"answer"}',
        acceptedTokens.contains(sent) ? 200 : 401,
      );
    });
    storage = FakeSecureStorage(token, refreshToken);
    auth = AuthState(
      storage: storage,
      now: () => testNow,
      httpClient: bff,
      baseUrl: 'http://bff',
    );
    api = ApiClient(httpClient: bff, auth: auth, baseUrl: 'http://bff');
  }

  setUp(() {
    requests = [];
    acceptedTokens = {newToken};
    refreshStatus = 200;
    offline = false;
  });

  tearDown(() {
    auth.dispose();
  });

  test('expired token is refreshed before the request is sent', () async {
    startApp(token: expiredToken);

    final response = await api.get('/users/me');

    expect(response.statusCode, 200);
    expect(jsonDecode(sentTo('/auth/refresh').single.body), {
      'refreshToken': 'refresh1',
    });
    expect(sentTo('/users/me').length, 1);
    expect(storage.token, newToken);
    expect(storage.refreshToken, 'refresh2');
    expect(auth.isLoggedIn, true);
  });

  test('user with an expired token is still logged in at app start', () async {
    startApp(token: expiredToken);

    expect(await auth.checkLogin(), true);
    expect(requests, isEmpty);
  });

  test('rejected token is refreshed and the request is sent again', () async {
    startApp(token: validToken);

    final response = await api.post('/food', body: {'name': 'rice'});

    expect(response.statusCode, 200);
    final sent = sentTo('/food');
    expect(sent.length, 2);
    expect(sent[1].headers['Authorization'], 'Bearer $newToken');
    expect(sent[1].body, sent[0].body);
  });

  test('request is only tried again once', () async {
    startApp(token: validToken);
    acceptedTokens = {};

    final response = await api.get('/users/me');

    expect(response.statusCode, 401);
    expect(sentTo('/users/me').length, 2);
    expect(sentTo('/auth/refresh').length, 1);
  });

  test('requests at the same time share one refresh', () async {
    for (final token in [expiredToken, validToken]) {
      requests.clear();
      startApp(token: token);

      final responses = await Future.wait([
        api.get('/users/me'),
        api.get('/food'),
        api.get('/sleep'),
      ]);

      expect(responses.map((response) => response.statusCode), [200, 200, 200]);
      expect(sentTo('/auth/refresh').length, 1);
    }
  });

  test('user is logged out when the refresh token is rejected', () async {
    for (final token in [expiredToken, validToken]) {
      startApp(token: token);
      refreshStatus = 401;
      var calls = 0;
      auth.addListener(() {
        if (!auth.isLoggedIn) calls++;
      });

      await api.get('/users/me');

      expect(auth.isLoggedIn, false);
      expect(storage.token, null);
      expect(storage.refreshToken, null);
      expect(calls, 1);
    }
  });

  test('no internet does not log the user out', () async {
    startApp(token: expiredToken);
    offline = true;

    await expectLater(
      api.get('/users/me'),
      throwsA(isA<http.ClientException>()),
    );
    expect(auth.isLoggedIn, true);
    expect(storage.refreshToken, 'refresh1');

    offline = false;
    expect((await api.get('/users/me')).statusCode, 200);
  });

  test('server error on refresh does not log the user out', () async {
    startApp(token: expiredToken);
    refreshStatus = 500;

    await expectLater(
      api.get('/users/me'),
      throwsA(isA<http.ClientException>()),
    );
    expect(auth.isLoggedIn, true);
    expect(storage.refreshToken, 'refresh1');
  });

  test('logout tells the BFF and removes both tokens', () async {
    startApp(token: validToken);
    await auth.checkLogin();

    await auth.logout();

    expect(jsonDecode(sentTo('/auth/logout').single.body), {
      'refreshToken': 'refresh1',
    });
    expect(storage.token, null);
    expect(storage.refreshToken, null);
  });

  test('logout works without internet', () async {
    startApp(token: validToken);
    await auth.checkLogin();
    offline = true;

    await auth.logout();

    expect(auth.isLoggedIn, false);
    expect(storage.refreshToken, null);
  });

  test('logout while refreshing does not log the user in again', () async {
    startApp(token: expiredToken);
    await auth.checkLogin();

    final request = auth.getToken();
    await auth.logout();

    expect(await request, null);
    expect(auth.isLoggedIn, false);
    expect(storage.token, null);
    expect(storage.refreshToken, null);
  });

  test('old request is not sent again as a different user', () async {
    startApp(token: validToken);
    await auth.checkLogin();
    await auth.saveLogin(makeToken(id: 'user2'), 'other');

    expect(await auth.tokenRejected(validToken), null);
    expect(auth.isLoggedIn, true);
  });
}
