import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract interface class FcmTokenDataSource {
  Future<String?> getToken();
}

class FirebaseFcmTokenDataSource implements FcmTokenDataSource {
  const FirebaseFcmTokenDataSource();

  @override
  Future<String?> getToken() => FirebaseMessaging.instance.getToken();
}

final fcmTokenDataSourceProvider = Provider<FcmTokenDataSource>(
  (ref) => const FirebaseFcmTokenDataSource(),
);

final fcmTokenProvider = FutureProvider<String?>((ref) async {
  try {
    return await ref.read(fcmTokenDataSourceProvider).getToken();
  } catch (_) {
    return null;
  }
});
