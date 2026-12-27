import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  static final SecureStorage instance = SecureStorage._();
  SecureStorage._();

  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(storageNamespace: 'ai.fullsterkur.app'),
    webOptions: WebOptions(
      dbName: 'ai.fullsterkur.app',
      publicKey: 'ai.fullsterkur.app',
    ),
  );

  Future<String?> getToken() async {
    return await _storage.read(key: 'token');
  }

  Future<void> saveToken(String token) async {
    await _storage.write(key: 'token', value: token);
  }

  Future<void> removeToken() async {
    await _storage.write(key: 'token', value: null);
  }

  Future<String?> readDiary(String key) => _storage.read(key: key);

  Future<void> writeDiary(String key, String value) =>
      _storage.write(key: key, value: value);
}
