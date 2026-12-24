import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class ReleaseTelemetry {
  const ReleaseTelemetry();

  Future<void> logBetaFeedbackSent({required String screenName});
}

class FirebaseReleaseTelemetry implements ReleaseTelemetry {
  const FirebaseReleaseTelemetry(this._analytics);

  final FirebaseAnalytics _analytics;

  @override
  Future<void> logBetaFeedbackSent({required String screenName}) async {
    try {
      await _analytics.logEvent(
        name: 'beta_feedback_sent',
        parameters: {'screen_name': screenName},
      );
    } on MissingPluginException {
      return;
    }
  }
}

final releaseTelemetryProvider = Provider<ReleaseTelemetry>(
  (ref) => FirebaseReleaseTelemetry(FirebaseAnalytics.instance),
);
