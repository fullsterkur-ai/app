import 'dart:async';
import 'dart:convert';

import 'package:app/core/clients/secure_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

/// Keeps track of whether the user is logged in.
///
/// One instance is provided at the app root and the router, the api client
/// and the auth service all use it. The BFF gives two tokens at login: an
/// access token that is sent with every request and lasts 1 hour, and a
/// refresh token that lasts 30 days and is only used to get a new access
/// token. The user is logged out when the refresh token is not accepted.
class AuthState extends ChangeNotifier with WidgetsBindingObserver {
  static final AuthState instance = AuthState();

  AuthState({
    SecureStorage? storage,
    DateTime Function()? now,
    http.Client? httpClient,
    this.baseUrl = const String.fromEnvironment('API_URL'),
  }) : storage = storage ?? SecureStorage.instance,
       now = now ?? DateTime.now,
       _client = httpClient ?? http.Client();

  final SecureStorage storage;
  final DateTime Function() now;
  final String baseUrl;
  final http.Client _client;

  bool _loaded = false; // true after the saved tokens have been read
  bool _loggedIn = false;
  String? _token;
  String? _refreshToken;
  Timer? _expiryTimer;
  Future<void>? _refreshing; // set while a refresh request is running

  bool get isLoggedIn => _loggedIn;

  /// Returns true if the user has a valid token, or a refresh token to get a
  /// new one with. The first call reads the saved tokens.
  Future<bool> checkLogin() async {
    if (!_loaded) {
      await _loadSavedTokens();
    }
    if (_loggedIn && _refreshToken == null && _tokenExpiry(_token) == null) {
      await logout();
    }
    return _loggedIn;
  }

  /// The token to send with api requests, or null if not logged in.
  /// Gets a new token first if the current one has expired.
  Future<String?> getToken() async {
    final loggedIn = await checkLogin();
    if (!loggedIn) return null;

    if (_tokenExpiry(_token) == null) {
      try {
        await _refresh();
      } catch (e) {
        // Could not reach the BFF. Keep the user logged in, the next request
        // will try again.
      }
    }
    return _token;
  }

  /// Saves the tokens from a successful login.
  /// Returns false if the token is not valid.
  Future<bool> saveLogin(String token, [String? refreshToken]) async {
    final expiry = _tokenExpiry(token);
    if (expiry == null) return false;

    _loaded = true;
    _setLoggedIn(token, refreshToken);
    await storage.saveToken(token);
    await storage.saveRefreshToken(refreshToken);
    return true;
  }

  Future<void> logout() async {
    final refreshToken = _refreshToken;
    await _clearLogin();
    if (refreshToken == null) return;

    try {
      // so the refresh token can not be used after this
      await _post('/auth/logout', refreshToken);
    } catch (e) {
      // no internet, but the user is still logged out on this device
    }
  }

  /// Called when the server returns 401 for a request sent with [token].
  /// Returns a new token to try the request again with, or null if there is
  /// none. Throws if the BFF can not be reached to get a new token.
  Future<String?> tokenRejected(String token) async {
    // If it is not the current token anymore, it was already refreshed by
    // another request or the user logged in again.
    if (token == _token) {
      await _refresh();
    }

    final newToken = _token;
    if (newToken == null || newToken == token) return null;
    // never send a request from an old login as a different user
    if (_claims(newToken)?['id'] != _claims(token)?['id']) return null;
    return newToken;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Timers can be paused while the app is in the background, so check the
    // token again when the user comes back to the app.
    if (state == AppLifecycleState.resumed) {
      checkLogin();
    }
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    super.dispose();
  }

  /// Gets new tokens from the BFF. Requests that need a new token at the same
  /// time share one refresh request.
  Future<void> _refresh() {
    return _refreshing ??= _sendRefresh().whenComplete(() {
      _refreshing = null;
    });
  }

  Future<void> _sendRefresh() async {
    final refreshToken = _refreshToken;
    if (refreshToken == null) {
      await _clearLogin();
      return;
    }

    final response = await _post('/auth/refresh', refreshToken);

    // the user logged out or logged in again while waiting
    if (refreshToken != _refreshToken) return;

    if (response.statusCode == 401) {
      await _clearLogin(); // the refresh token has expired too
      return;
    }
    if (response.statusCode != 200) {
      throw http.ClientException('Could not refresh the token');
    }

    final body = jsonDecode(response.body)['body'];
    final saved = await saveLogin(body['token'], body['refreshToken']);
    if (!saved) await _clearLogin();
  }

  // Uses its own request because ApiClient asks this class for the token.
  Future<http.Response> _post(String path, String refreshToken) {
    return _client
        .post(
          Uri.parse('$baseUrl$path'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'refreshToken': refreshToken}),
        )
        .timeout(const Duration(seconds: 15));
  }

  Future<void> _clearLogin() async {
    _expiryTimer?.cancel();
    _token = null;
    _refreshToken = null;
    _loaded = true;
    if (_loggedIn) {
      _loggedIn = false;
      notifyListeners(); // the router listens and goes to /signin
    }
    await storage.removeToken();
  }

  Future<void> _loadSavedTokens() async {
    String? token;
    String? refreshToken;
    try {
      token = await storage.getToken();
      refreshToken = await storage.getRefreshToken();
    } catch (e) {
      token = null; // could not read secure storage, so treat as logged out
    }
    if (_loaded) return; // logged in or loaded while reading
    _loaded = true;
    if (token == null) return;

    // an expired token is fine if there is a refresh token
    final valid = refreshToken != null
        ? _claims(token) != null
        : _tokenExpiry(token) != null;
    if (valid) {
      _setLoggedIn(token, refreshToken);
    } else {
      await storage.removeToken(); // expired or broken token
    }
  }

  void _setLoggedIn(String token, String? refreshToken) {
    _token = token;
    _refreshToken = refreshToken;

    // without a refresh token, log out automatically when the token expires
    _expiryTimer?.cancel();
    final expiry = _tokenExpiry(token);
    if (refreshToken == null && expiry != null) {
      _expiryTimer = Timer(expiry.difference(now()), logout);
    }

    if (!_loggedIn) {
      _loggedIn = true;
      notifyListeners();
    }
  }

  /// Returns when the token expires, or null if it has already expired or is
  /// not a token from our BFF.
  DateTime? _tokenExpiry(String? token) {
    final claims = _claims(token);
    if (claims == null) return null;

    final expiry = DateTime.fromMillisecondsSinceEpoch(claims['exp'] * 1000);
    if (expiry.isBefore(now())) return null;
    return expiry;
  }

  /// Reads the token without checking the signature, only the BFF can do
  /// that. Returns null if it is not a token from our BFF (it must have `id`
  /// and `exp` claims).
  Map<String, dynamic>? _claims(String? token) {
    final parts = token?.split('.') ?? [];
    if (parts.length != 3) return null;

    try {
      final payload = base64Url.normalize(parts[1]);
      final Map<String, dynamic> claims = jsonDecode(
        utf8.decode(base64Url.decode(payload)),
      );
      if (claims['id'] == null || claims['exp'] is! int) return null;
      return claims;
    } catch (e) {
      return null;
    }
  }
}
