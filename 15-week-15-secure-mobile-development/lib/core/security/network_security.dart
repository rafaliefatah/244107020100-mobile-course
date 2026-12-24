import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// Konfigurasi base URL non-rahasia melalui `--dart-define=API_BASE_URL=...`.
const String defaultApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://example-campus-api.test',
);

/// Memastikan base URL selalu menggunakan skema HTTPS dan memiliki host valid.
Uri validateHttpsBaseUrl(String rawUrl) {
  final trimmed = rawUrl.trim();
  final uri = Uri.tryParse(trimmed);
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
    throw ArgumentError.value(rawUrl, 'rawUrl', 'URL API tidak valid.');
  }
  if (uri.scheme.toLowerCase() != 'https') {
    throw ArgumentError.value(
      rawUrl,
      'rawUrl',
      'Komunikasi API wajib menggunakan HTTPS.',
    );
  }
  return uri;
}

/// Membangun instance [Dio] yang menolak trafik cleartext dan sertifikat palsu.
///
/// Jika [pinnedCaBytes] diberikan, hanya CA/sertifikat tersebut yang dipercaya.
/// Tanpa [pinnedCaBytes], validasi TLS standar sistem tetap aktif.
Dio buildPinnedDio({
  required String baseUrl,
  List<int>? pinnedCaBytes,
  Duration connectTimeout = const Duration(seconds: 10),
  Duration receiveTimeout = const Duration(seconds: 15),
}) {
  final validated = validateHttpsBaseUrl(baseUrl);
  final dio = Dio(
    BaseOptions(
      baseUrl: validated.toString(),
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
    ),
  );

  if (pinnedCaBytes != null) {
    if (pinnedCaBytes.isEmpty) {
      throw ArgumentError.value(
        pinnedCaBytes,
        'pinnedCaBytes',
        'Sertifikat CA untuk pinning tidak boleh kosong.',
      );
    }
    final context = SecurityContext(withTrustedRoots: false)
      ..setTrustedCertificatesBytes(pinnedCaBytes);
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient(context: context);
        client.badCertificateCallback = (_, _, _) => false;
        return client;
      },
    );
  } else {
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        client.badCertificateCallback = (_, _, _) => false;
        return client;
      },
    );
  }

  return dio;
}

