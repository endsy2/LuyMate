import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/features/auth/data/auth_service.dart';

import '../../support/fake_server.dart';

const register = '/api/v1/auth/register-device';
const refresh = '/api/v1/auth/refresh';
const daily = '/api/v1/analytics/daily';

({Dio api, FakeServer server, FlutterSecureStorage storage}) setup(FakeServer server) {
  final storage = const FlutterSecureStorage();
  final authDio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
  final api = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
  api.interceptors.add(AuthInterceptor(AuthService(storage, authDio), api));
  return (api: api, server: server, storage: storage);
}

int issued = 0;
Map<String, Object> tokens() {
  issued++;
  return {'accessToken': 'access$issued', 'refreshToken': 'refresh$issued', 'expiresIn': 3600};
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    issued = 0;
  });

  test('fresh install registers once, stores tokens in secure storage, and reuses them', () async {
    final s = setup(
      FakeServer((o) => o.path == register ? (201, tokens()) : (200, {'ok': o.headers['authorization']})),
    );
    final results = await Future.wait([s.api.get<Map<String, dynamic>>(daily), s.api.get<Map<String, dynamic>>(daily)]);
    await s.api.get<Map<String, dynamic>>(daily);

    expect(s.server.count(register), 1);
    expect(results.map((r) => r.data!['ok']), everyElement('Bearer access1'));
    expect(await s.storage.read(key: accessTokenKey), 'access1');
    expect(await s.storage.read(key: 'refresh_token'), 'refresh1');
    final body = s.server.requests.firstWhere((r) => r.path == register).data as Map;
    expect(body['deviceId'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(body['locale'], 'km');
  });

  test('an expired access token triggers one refresh, then the request is retried', () async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'old', 'refresh_token': 'r0', 'device_id': 'd'});
    final s = setup(
      FakeServer((o) {
        if (o.path == refresh) return (200, tokens());
        if (o.headers['authorization'] == 'Bearer old') {
          return (
            401,
            {
              'error': {'code': 'UNAUTHENTICATED', 'message': 'x'},
            },
          );
        }
        return (200, {'ok': true});
      }),
    );
    final both = await Future.wait([s.api.get<Map<String, dynamic>>(daily), s.api.get<Map<String, dynamic>>(daily)]);
    expect(both.map((r) => r.statusCode), [200, 200]);
    expect(s.server.count(refresh), 1);
    expect(s.server.count(register), 0);
    expect(s.server.requests.firstWhere((r) => r.path == refresh).data, {'refreshToken': 'r0'});
    expect(await s.storage.read(key: accessTokenKey), 'access1');
  });

  test('refresh failure clears tokens and registers again with the same deviceId', () async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'old', 'refresh_token': 'reused', 'device_id': 'dev-1'});
    final s = setup(
      FakeServer((o) {
        if (o.path == refresh) {
          return (
            401,
            {
              'error': {'code': 'REFRESH_TOKEN_REUSED', 'message': 'x'},
            },
          );
        }
        if (o.path == register) return (200, tokens());
        if (o.headers['authorization'] == 'Bearer old') return (401, <String, Object>{});
        return (200, {'ok': true});
      }),
    );
    final res = await s.api.get<Map<String, dynamic>>(daily);
    expect(res.statusCode, 200);
    expect(s.server.count(refresh), 1);
    expect(s.server.count(register), 1);
    expect((s.server.requests.firstWhere((r) => r.path == register).data as Map)['deviceId'], 'dev-1');
    expect(await s.storage.read(key: 'refresh_token'), 'refresh1');
  });

  test('a request that is still 401 after renewing is not retried forever', () async {
    final s = setup(
      FakeServer(
        (o) => o.path == register || o.path == refresh
            ? (200, tokens())
            : (
                401,
                {
                  'error': {'code': 'UNAUTHENTICATED', 'message': 'x'},
                },
              ),
      ),
    );
    await expectLater(s.api.get<Map<String, dynamic>>(daily), throwsA(isA<DioException>()));
    expect(s.server.count(daily), 2);
  });

  test('public routes get no token', () async {
    final s = setup(FakeServer((o) => (200, {'auth': o.headers['authorization']})));
    final res = await s.api.get<Map<String, dynamic>>('/health');
    expect(res.data!['auth'], isNull);
    expect(s.server.count(register), 0);
  });
}
