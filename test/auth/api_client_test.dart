import 'package:app/core/auth_state.dart';
import 'package:app/core/clients/api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fakes.dart';

void main() {
  late String token;
  late FakeSecureStorage storage;
  late AuthState auth;
  late List<http.Request> sentRequests;

  setUp(() {
    token = makeToken();
    storage = FakeSecureStorage(token);
    auth = AuthState(storage: storage, now: () => testNow);
    sentRequests = [];
  });

  tearDown(() {
    auth.dispose();
  });

  // api client where the server always answers with [statusCode]
  ApiClient serverReturns(int statusCode) {
    final server = MockClient((request) async {
      sentRequests.add(request);
      return http.Response('{"success":false,"body":"error"}', statusCode);
    });
    return ApiClient(httpClient: server, auth: auth, baseUrl: 'http://bff');
  }

  test('valid token is sent and the user stays logged in', () async {
    final response = await serverReturns(200).get('/users/me');

    expect(response.success, true);
    expect(sentRequests[0].headers['Authorization'], 'Bearer $token');
    expect(auth.isLoggedIn, true);
  });

  test('401 response logs the user out', () async {
    await serverReturns(401).get('/users/me');

    expect(auth.isLoggedIn, false);
    expect(storage.token, null);
  });

  test('403 response does not log the user out', () async {
    await serverReturns(403).get('/users/me');

    expect(auth.isLoggedIn, true);
    expect(storage.token, token);
  });

  test('404 response does not log the user out', () async {
    await serverReturns(404).get('/users/me');

    expect(auth.isLoggedIn, true);
  });

  test('500 response does not log the user out', () async {
    await serverReturns(500).get('/users/me');

    expect(auth.isLoggedIn, true);
  });

  test('network error does not log the user out', () async {
    final offline = MockClient((request) async {
      throw http.ClientException('no internet');
    });
    final client = ApiClient(
      httpClient: offline,
      auth: auth,
      baseUrl: 'http://bff',
    );

    await expectLater(
      client.get('/users/me'),
      throwsA(isA<http.ClientException>()),
    );
    expect(auth.isLoggedIn, true);
    expect(storage.token, token);
  });

  test('wrong password on login does not log the user out', () async {
    await serverReturns(401)
        .post('/auth/login', body: {'email': 'a@b.com', 'password': 'wrong'});

    expect(auth.isLoggedIn, true);
  });

  test('no Authorization header is sent without a token', () async {
    storage.token = null;

    await serverReturns(401).get('/users/me');

    expect(sentRequests[0].headers.containsKey('Authorization'), false);
    expect(auth.isLoggedIn, false);
  });

  test('expired token is not sent', () async {
    storage.token = makeToken(validFor: const Duration(minutes: -1));

    await serverReturns(200).get('/users/me');

    expect(sentRequests[0].headers.containsKey('Authorization'), false);
    expect(auth.isLoggedIn, false);
  });
}
