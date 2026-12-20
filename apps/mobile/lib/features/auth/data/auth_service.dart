import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _deviceIdKey = 'device_id';
const accessTokenKey = 'access_token';
const _refreshTokenKey = 'refresh_token';

/// Password-less device session (server: LM-010). Tokens live only in secure storage and are never logged.
class AuthService {
  AuthService(this._storage, this._dio, {String Function()? locale}) : _locale = locale ?? (() => 'km');

  final FlutterSecureStorage _storage;

  /// A client without the auth interceptor, used only for /auth calls.
  final Dio _dio;
  final String Function() _locale;
  Future<void>? _inFlight;

  /// The current access token, registering this device first if it has no session.
  Future<String> accessToken() async {
    final token = await _storage.read(key: accessTokenKey);
    if (token != null) return token;
    await _singleFlight(_register);
    return (await _storage.read(key: accessTokenKey))!;
  }

  /// Called after a 401: rotates the refresh token; if that fails, clears the session and registers again.
  /// Concurrent callers share one attempt, so a burst of 401s causes one refresh.
  Future<void> renew() => _singleFlight(() async {
    final refresh = await _storage.read(key: _refreshTokenKey);
    if (refresh != null) {
      try {
        final res = await _dio.post<Map<String, dynamic>>('/api/v1/auth/refresh', data: {'refreshToken': refresh});
        return await _save(res.data!);
      } on DioException catch (e) {
        if (e.response?.statusCode != 401) rethrow;
      }
    }
    await _storage.delete(key: accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _register();
  });

  /// Forgets this device's session and id, like a fresh install (after account deletion).
  Future<void> signOut() async {
    for (final key in [accessTokenKey, _refreshTokenKey, _deviceIdKey]) {
      await _storage.delete(key: key);
    }
  }

  Future<void> _singleFlight(Future<void> Function() run) {
    return _inFlight ??= run().whenComplete(() => _inFlight = null);
  }

  Future<void> _register() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/auth/register-device',
      data: {'deviceId': await _deviceId(), 'locale': _locale()},
    );
    await _save(res.data!);
  }

  Future<void> _save(Map<String, dynamic> body) async {
    await _storage.write(key: accessTokenKey, value: body['accessToken'] as String);
    await _storage.write(key: _refreshTokenKey, value: body['refreshToken'] as String);
  }

  /// A random UUID v4 generated once per install and kept in secure storage.
  Future<String> _deviceId() async {
    final existing = await _storage.read(key: _deviceIdKey);
    if (existing != null) return existing;
    final id = uuidV4();
    await _storage.write(key: _deviceIdKey, value: id);
    return id;
  }
}

String uuidV4([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

/// Adds the bearer token to API calls and, on a 401, renews the session once and retries the request.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._auth, this._dio);
  final AuthService _auth;
  final Dio _dio;
  static const _retried = 'auth_retried';

  bool _needsAuth(RequestOptions o) => o.path.startsWith('/api/v1/') && !o.path.startsWith('/api/v1/auth/');

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_needsAuth(options)) return handler.next(options);
    try {
      options.headers['authorization'] = 'Bearer ${await _auth.accessToken()}';
      handler.next(options);
    } on DioException catch (e) {
      handler.reject(e);
    } catch (e) {
      // e.g. a keystore error from secure storage: fail the request instead of leaving it hanging.
      handler.reject(DioException(requestOptions: options, error: e));
    }
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final o = err.requestOptions;
    if (err.response?.statusCode != 401 || !_needsAuth(o) || o.extra[_retried] == true) {
      return handler.next(err);
    }
    try {
      await _auth.renew();
      o.extra[_retried] = true;
      o.headers['authorization'] = 'Bearer ${await _auth.accessToken()}';
      handler.resolve(await _dio.fetch<dynamic>(o));
    } on DioException catch (e) {
      handler.next(e);
    } catch (e) {
      handler.next(DioException(requestOptions: o, error: e));
    }
  }
}
