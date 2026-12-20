import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

class Category {
  const Category({
    required this.key,
    required this.kind,
    required this.nameKm,
    required this.nameEn,
    this.system = true,
  });
  factory Category.fromJson(Map<String, dynamic> j) => Category(
    key: j['key'] as String,
    kind: j['kind'] as String,
    nameKm: j['nameKm'] as String,
    nameEn: j['nameEn'] as String,
    system: j['system'] as bool? ?? false,
  );
  final String key;

  /// "expense" or "income".
  final String kind;
  final String nameKm;
  final String nameEn;
  final bool system;
  String name({required bool khmer}) => khmer ? nameKm : nameEn;
}

class CategoriesRepository {
  CategoriesRepository(this._dio);
  final Dio _dio;

  Future<List<Category>> list() => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/v1/categories');
    return [for (final c in res.data!['categories'] as List) Category.fromJson(c as Map<String, dynamic>)];
  });

  Future<Category> create({required String kind, required String nameKm, required String nameEn}) => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/categories',
      data: {'kind': kind, 'nameKm': nameKm, 'nameEn': nameEn},
    );
    return Category.fromJson(res.data!);
  });
}

final categoriesRepositoryProvider = Provider<CategoriesRepository>(
  (ref) => CategoriesRepository(ref.watch(dioProvider)),
);
final categoriesProvider = FutureProvider<List<Category>>((ref) => ref.watch(categoriesRepositoryProvider).list());
