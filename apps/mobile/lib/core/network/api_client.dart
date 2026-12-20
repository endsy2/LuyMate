import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/auth/data/auth_service.dart';
import '../../features/settings/application/locale_controller.dart';
import '../config/app_config.dart';

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) => const FlutterSecureStorage());

BaseOptions _baseOptions() => BaseOptions(
  baseUrl: AppConfig.apiBaseUrl,
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 30),
);

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(
    ref.watch(secureStorageProvider),
    Dio(_baseOptions()),
    locale: () => ref.read(localeControllerProvider).languageCode,
  ),
);

/// Shared HTTP client: signs in silently on first use and renews the session on a 401.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(_baseOptions());
  dio.interceptors.add(AuthInterceptor(ref.watch(authServiceProvider), dio));
  return dio;
});
