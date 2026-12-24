import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AiApiKeyDataSource {
  AiApiKeyDataSource({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage(aOptions: _androidOpts);

  static const _androidOpts = AndroidOptions();

  final FlutterSecureStorage _storage;
  static const keyName = 'ai_api_key';

  Future<String?> read() => _storage.read(key: keyName);

  Future<void> save(String key) =>
      _storage.write(key: keyName, value: key.trim());

  Future<void> clear() => _storage.delete(key: keyName);
}
