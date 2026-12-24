import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/notifications/push_service.dart';
import 'core/telemetry/crash_reporting.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();
  installCrashReporting(
    onFlutterError: FirebaseCrashlytics.instance.recordFlutterFatalError,
    onPlatformError: (error, stack, {required fatal}) =>
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: fatal),
  );

  registerBackgroundHandler();
  runApp(const ProviderScope(child: CampusNotifyApp()));
}
