import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../security/network_security.dart';

final dioProvider = Provider<Dio>(
  (ref) => buildPinnedDio(baseUrl: defaultApiBaseUrl),
);
