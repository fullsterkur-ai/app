import 'dart:async';
import 'dart:convert';

import 'package:app/core/clients/secure_storage.dart';
import 'package:flutter/widgets.dart';

/// Keeps track of whether the user is logged in.
///
/// One instance is provided at the app root and the router, the api client
/// and the auth service all use it. Tokens from the BFF last 1 hour and there
/// is no refresh token, so when the token expires or the server rejects it
/// the user is logged out and the router sends them to the sign in page.
class AuthState extends ChangeNotifier with WidgetsBindingObserver {
  static final AuthState instance = AuthState();

  AuthState({SecureStorage? storage, DateTime Function()? now})
    : storage = storage ?? SecureStorage.instance,
      now = now ?? DateTime.now;

  final SecureStorage storage;
  final DateTime Function() now;

  bool _loaded = false; // true after the saved token has been read
  bool _loggedIn = false;
  String? _token;
  Timer? _expiryTimer;

  bool get isLoggedIn => _loggedIn;

  /// Returns true if the user has a valid token.
  /// The first call reads the saved token, later calls check it has not
  /// expired.
  Future<bool> checkLogin() async {
    if (!_loaded) {
      await _loadSavedToken();
    }
    if (_loggedIn && _tokenExpiry(_token!) == null) {
      await logout();
    }
    return _loggedIn;
  }

  /// The token to send with api requests, or null if not logged in.
  Future<String?> getToken() async {
    final loggedIn = await checkLogin();
    if (!loggedIn) return null;
    return _token;
  }

  /// Saves the token from a successful login.
  /// Returns false if the token is not valid.
  Future<bool> saveLogin(String token) async {
    final expiry = _tokenExpiry(token);
    if (expiry == null) return false;

    await storage.saveToken(token);
    _loaded = true;
    _setLoggedIn(token, expiry);
    return true;
  }

  Future<void> logout() async {
    _expiryTimer?.cancel();
    _token = null;
    _loaded = true;
    if (_loggedIn) {
      _loggedIn = false;
      notifyListeners(); // the router listens and goes to /signin
    }
    await storage.removeToken();
  }

  /// Called when the server returns 401 for a request sent with [token].
  Future<void> tokenRejected(String token) async {
    // Only log out if it is still the current token, so a slow request from
    // an old login does not log out a new one.
    if (token == _token) {
      // TODO: when the BFF supports refresh tokens, try to refresh here first
      // and only log out if the refresh token has also expired.
      await logout();
    }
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

  Future<void> _loadSavedToken() async {
    String? token;
    try {
      token = await storage.getToken();
    } catch (e) {
      token = null; // could not read secure storage, so treat as logged out
    }
    _loaded = true;
    if (token == null) return;

    final expiry = _tokenExpiry(token);
    if (expiry == null) {
      await storage.removeToken(); // expired or broken token
    } else {
      _setLoggedIn(token, expiry);
    }
  }

  void _setLoggedIn(String token, DateTime expiry) {
    _token = token;

    // log out automatically when the token expires
    _expiryTimer?.cancel();
    _expiryTimer = Timer(expiry.difference(now()), logout);

    if (!_loggedIn) {
      _loggedIn = true;
      notifyListeners();
    }
  }

  /// Returns when the token expires, or null if it has already expired or is
  /// not a token from our BFF (it must have `id` and `exp` claims).
  /// The signature can only be checked by the BFF.
  DateTime? _tokenExpiry(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;

    Map<String, dynamic> claims;
    try {
      final payload = base64Url.normalize(parts[1]);
      claims = jsonDecode(utf8.decode(base64Url.decode(payload)));
    } catch (e) {
      return null;
    }

    if (claims['id'] == null || claims['exp'] is! int) return null;

    final expiry = DateTime.fromMillisecondsSinceEpoch(claims['exp'] * 1000);
    if (expiry.isBefore(now())) return null;
    return expiry;
  }
}
