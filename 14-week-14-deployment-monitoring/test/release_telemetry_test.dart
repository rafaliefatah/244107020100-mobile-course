import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_notify/core/notifications/fcm_token_provider.dart';
import 'package:campus_notify/core/telemetry/crash_reporting.dart';
import 'package:campus_notify/core/telemetry/release_telemetry.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/presentation/pages/announcement_list_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcement_providers.dart';

class _FakeFcmTokenDataSource implements FcmTokenDataSource {
  const _FakeFcmTokenDataSource();

  @override
  Future<String?> getToken() async => 'test-token-123456789';
}

class _SpyTelemetry implements ReleaseTelemetry {
  final List<String> events = [];
  final List<Map<String, Object?>> parameters = [];

  @override
  Future<void> logBetaFeedbackSent({required String screenName}) async {
    events.add('beta_feedback_sent');
    parameters.add({'screen_name': screenName});
  }
}

void main() {
  group('Crashlytics wiring - penanganan error fatal', () {
    test('memasang FlutterError.onError dan PlatformDispatcher.onError', () {
      final previousFlutter = FlutterError.onError;
      final previousPlatform = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = previousFlutter;
        PlatformDispatcher.instance.onError = previousPlatform;
      });

      final flutterErrors = <FlutterErrorDetails>[];
      final platformErrors = <({Object error, bool fatal})>[];

      installCrashReporting(
        onFlutterError: flutterErrors.add,
        onPlatformError: (error, stack, {required fatal}) {
          platformErrors.add((error: error, fatal: fatal));
        },
      );

      final details = FlutterErrorDetails(exception: Exception('ui-error'));
      FlutterError.onError?.call(details);
      final handled = PlatformDispatcher.instance.onError?.call(
        Exception('async-error'),
        StackTrace.empty,
      );

      expect(flutterErrors, hasLength(1));
      expect(flutterErrors.single.exception.toString(), contains('ui-error'));
      expect(handled, isTrue);
      expect(platformErrors, hasLength(1));
      expect(platformErrors.single.fatal, isTrue);
      expect(platformErrors.single.error.toString(), contains('async-error'));
    });
  });

  group('Analytics - event beta non-sensitif', () {
    testWidgets('tombol masukan beta memicu beta_feedback_sent tanpa PII', (
      tester,
    ) async {
      final telemetry = _SpyTelemetry();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            announcementListProvider.overrideWith(
              (ref) async => (announcements: <Announcement>[], message: null),
            ),
            fcmTokenDataSourceProvider.overrideWithValue(
              const _FakeFcmTokenDataSource(),
            ),
            releaseTelemetryProvider.overrideWithValue(telemetry),
          ],
          child: const MaterialApp(home: AnnouncementListPage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.feedback_outlined));
      await tester.pumpAndSettle();

      expect(telemetry.events, ['beta_feedback_sent']);
      expect(telemetry.parameters, [
        {'screen_name': 'home'},
      ]);
      final serialized = telemetry.parameters.toString();
      expect(serialized, isNot(contains('test-token')));
      expect(serialized, isNot(contains('@')));
      expect(find.text('Masukan beta dicatat.'), findsOneWidget);
    });
  });
}
