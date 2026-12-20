import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

class HealthRepository {
  HealthRepository(this._dio);
  final Dio _dio;

  Future<bool> isApiHealthy() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/health');
      return res.data?['status'] == 'ok';
    } on DioException {
      return false;
    }
  }
}

final healthRepositoryProvider = Provider<HealthRepository>((ref) => HealthRepository(ref.watch(dioProvider)));

final apiHealthProvider = FutureProvider<bool>((ref) => ref.watch(healthRepositoryProvider).isApiHealthy());
