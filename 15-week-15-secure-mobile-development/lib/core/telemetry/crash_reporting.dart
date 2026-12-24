import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show FlutterError, FlutterErrorDetails;

typedef FlutterErrorReporter = void Function(FlutterErrorDetails details);
typedef PlatformErrorReporter = void Function(
  Object error,
  StackTrace stack, {
  required bool fatal,
});

void installCrashReporting({
  required FlutterErrorReporter onFlutterError,
  required PlatformErrorReporter onPlatformError,
}) {
  FlutterError.onError = onFlutterError;
  PlatformDispatcher.instance.onError = (error, stack) {
    onPlatformError(error, stack, fatal: true);
    return true;
  };
}
