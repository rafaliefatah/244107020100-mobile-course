import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_notify/core/security/log_sanitizer.dart';
import 'package:campus_notify/core/security/network_security.dart';
import 'package:campus_notify/features/auth/data/data_sources/token_local_data_source.dart';

class _RecordingSecureStorage extends FlutterSecureStorage {
  _RecordingSecureStorage() : super();

  final Map<String, String> values = {};
  final List<String> deletedKeys = [];
  bool deleteAllCalled = false;

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return values[key];
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    deletedKeys.add(key);
    values.remove(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    deleteAllCalled = true;
    values.clear();
  }
}

void main() {
  group('TokenLocalDataSource - secure storage scoping', () {
    test('clear hanya menghapus access_token dan refresh_token', () async {
      final storage = _RecordingSecureStorage();
      storage.values['ai_api_key'] = 'DUMMY_KEY_DO_NOT_DELETE';
      final dataSource = TokenLocalDataSource(storage: storage);

      await dataSource.save(access: 'acc-123', refresh: 'ref-456');
      expect(await dataSource.readAccess(), 'acc-123');
      expect(await dataSource.readRefresh(), 'ref-456');

      await dataSource.clear();

      expect(storage.deleteAllCalled, isFalse);
      expect(storage.deletedKeys, ['access_token', 'refresh_token']);
      expect(await dataSource.readAccess(), isNull);
      expect(await dataSource.readRefresh(), isNull);
      expect(storage.values['ai_api_key'], 'DUMMY_KEY_DO_NOT_DELETE');
    });
  });

  group('Network security - HTTPS enforcement & fail-closed pinning', () {
    test('menerima base URL HTTPS yang valid', () {
      final uri = validateHttpsBaseUrl('https://api.example.ac.id/v1');
      expect(uri.scheme, 'https');
      expect(uri.host, 'api.example.ac.id');
    });

    test('menolak HTTP cleartext, URL kosong, dan URL tidak valid', () {
      expect(
        () => validateHttpsBaseUrl('http://api.example.ac.id'),
        throwsArgumentError,
      );
      expect(() => validateHttpsBaseUrl(''), throwsArgumentError);
      expect(() => validateHttpsBaseUrl('not-a-url'), throwsArgumentError);
    });

    test('buildPinnedDio menolak cleartext dan byte CA kosong', () {
      expect(
        () => buildPinnedDio(baseUrl: 'http://insecure.example.test'),
        throwsArgumentError,
      );
      expect(
        () => buildPinnedDio(
          baseUrl: 'https://api.example.ac.id',
          pinnedCaBytes: const [],
        ),
        throwsArgumentError,
      );
    });

    test('buildPinnedDio menetapkan timeout eksplisit pada HTTPS', () {
      final dio = buildPinnedDio(baseUrl: 'https://api.example.ac.id');
      expect(dio.options.baseUrl, 'https://api.example.ac.id');
      expect(dio.options.connectTimeout, const Duration(seconds: 10));
      expect(dio.options.receiveTimeout, const Duration(seconds: 15));
    });
  });

  group('Log sanitizer - redaksi kredensial dan PII', () {
    test('menyamarkan Bearer token, API key, email, NIK, dan telepon', () {
      const raw =
          'Req Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.dummy '
          'AIzaSyDummyKeyForTest1234567890 '
          'access_token=tok_abc fcm_token: fcm_xyz '
          'user=mhs@kampus.ac.id nik=3573012345678901 phone=081234567890';

      final redacted = redactSensitiveData(raw);

      expect(redacted, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(redacted, isNot(contains('AIzaSyDummyKeyForTest')));
      expect(redacted, isNot(contains('tok_abc')));
      expect(redacted, isNot(contains('fcm_xyz')));
      expect(redacted, isNot(contains('mhs@kampus.ac.id')));
      expect(redacted, isNot(contains('3573012345678901')));
      expect(redacted, isNot(contains('081234567890')));
      expect(redacted, contains('Bearer [REDACTED]'));
      expect(redacted, contains('[REDACTED_API_KEY]'));
      expect(redacted, contains('[EMAIL]'));
      expect(redacted, contains('[NIK]'));
      expect(redacted, contains('[PHONE]'));
    });

    test('tidak mengubah pesan teknis non-sensitif', () {
      const raw = 'GET /announcements status=200 durationMs=42';
      expect(redactSensitiveData(raw), raw);
    });
  });
}

