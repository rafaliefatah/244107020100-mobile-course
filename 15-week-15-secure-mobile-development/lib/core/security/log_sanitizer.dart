import 'dart:developer' as developer;

import 'package:flutter/foundation.dart' show kDebugMode;

final _bearerPattern = RegExp(
  r'Bearer\s+[A-Za-z0-9._~+/=-]+',
  caseSensitive: false,
);
final _googleApiKeyPattern = RegExp(r'AIza[0-9A-Za-z\-_]{20,}');
final _sensitiveFieldPattern = RegExp(
  r'(api[_-]?key|x-goog-api-key|access[_-]?token|refresh[_-]?token|fcm[_-]?token|password)\s*[:=]\s*[^\s,;\}]+',
  caseSensitive: false,
);
final _emailPattern = RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}');
final _nikPattern = RegExp(r'\b\d{16}\b');
final _phonePattern = RegExp(r'(?:\+62|62|0)8\d{7,11}\b');

/// Menyamarkan kredensial, token, dan data pribadi sebelum dicatat ke log.
String redactSensitiveData(String input) {
  return input
      .replaceAll(_bearerPattern, 'Bearer [REDACTED]')
      .replaceAll(_googleApiKeyPattern, '[REDACTED_API_KEY]')
      .replaceAllMapped(
        _sensitiveFieldPattern,
        (match) => '${match.group(1)}=[REDACTED]',
      )
      .replaceAll(_emailPattern, '[EMAIL]')
      .replaceAll(_nikPattern, '[NIK]')
      .replaceAll(_phonePattern, '[PHONE]');
}

/// Mencatat log hanya pada mode debug dengan isi yang sudah disamarkan.
void safeDebugLog(String message, {String name = 'app.debug'}) {
  if (!kDebugMode) return;
  developer.log(redactSensitiveData(message), name: name);
}

