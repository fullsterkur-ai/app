import 'dart:convert';

import 'package:app/core/clients/secure_storage.dart';

// fixed time so the tests do not depend on the real clock
final testNow = DateTime.utc(2026, 12, 23, 12);

/// Makes a token that looks like the ones the BFF gives (`id` and `exp`).
/// The signature is fake because the app never checks it.
String makeToken({Duration validFor = const Duration(hours: 1), String? id}) {
  final expiry = testNow.add(validFor).millisecondsSinceEpoch ~/ 1000;
  final claims = {'id': id ?? 'user1', 'exp': expiry};

  final header = base64Url.encode(utf8.encode('{"alg":"HS256"}'));
  final payload = base64Url.encode(utf8.encode(jsonEncode(claims)));
  return '$header.$payload.signature';
}

/// Makes a token that is missing the `id` claim.
String makeTokenWithoutId() {
  final expiry = testNow.add(const Duration(hours: 1));
  final claims = {'exp': expiry.millisecondsSinceEpoch ~/ 1000};
  final payload = base64Url.encode(utf8.encode(jsonEncode(claims)));
  return 'header.$payload.signature';
}

/// Stores the token in memory instead of the phone's secure storage.
class FakeSecureStorage implements SecureStorage {
  FakeSecureStorage([this.token, this.refreshToken]);

  String? token;
  String? refreshToken;

  @override
  Future<String?> getToken() async {
    return token;
  }

  @override
  Future<void> saveToken(String token) async {
    this.token = token;
  }

  @override
  Future<String?> getRefreshToken() async {
    return refreshToken;
  }

  @override
  Future<void> saveRefreshToken(String? token) async {
    refreshToken = token;
  }

  @override
  Future<void> removeToken() async {
    token = null;
    refreshToken = null;
  }

  /// The diary cache, kept in memory like the token.
  final diary = <String, String>{};

  @override
  Future<String?> readDiary(String key) async => diary[key];

  @override
  Future<void> writeDiary(String key, String value) async {
    diary[key] = value;
  }
}
