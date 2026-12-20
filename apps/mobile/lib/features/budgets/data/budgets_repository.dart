import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

enum BudgetLevel { ok, near, over }

class Budget {
  const Budget({
    required this.id,
    required this.categoryKey,
    required this.nameKm,
    required this.nameEn,
    required this.limit,
    required this.spent,
  });
  factory Budget.fromJson(Map<String, dynamic> j) {
    final c = Currency.fromCode(j['currency'] as String);
    return Budget(
      id: j['id'] as String,
      categoryKey: j['categoryKey'] as String,
      nameKm: j['nameKm'] as String,
      nameEn: j['nameEn'] as String,
      limit: Money(j['limitMinor'] as int, c),
      spent: Money(j['spentMinor'] as int, c),
    );
  }
  final String id;
  final String categoryKey;
  final String nameKm;
  final String nameEn;
  final Money limit;
  final Money spent;

  /// Integer percentage of the limit used (no floating point on money).
  int get percentUsed => limit.minor == 0 ? 0 : spent.minor * 100 ~/ limit.minor;
  BudgetLevel get level => percentUsed >= 100
      ? BudgetLevel.over
      : percentUsed >= 80
      ? BudgetLevel.near
      : BudgetLevel.ok;
}

class BudgetsRepository {
  BudgetsRepository(this._dio);
  final Dio _dio;

  Future<List<Budget>> list({String? month}) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/v1/budgets', queryParameters: {'month': ?month});
    return [for (final b in res.data!['budgets'] as List) Budget.fromJson(b as Map<String, dynamic>)];
  });

  Future<Budget> put({required String categoryKey, required Money limit, required String month}) => guardApi(() async {
    final res = await _dio.put<Map<String, dynamic>>(
      '/api/v1/budgets',
      data: {'categoryKey': categoryKey, 'currency': limit.currency.code, 'month': month, 'limitMinor': limit.minor},
    );
    return Budget.fromJson(res.data!);
  });

  Future<void> delete(String id) => guardApi(() => _dio.delete<void>('/api/v1/budgets/$id'));
}

final budgetsRepositoryProvider = Provider<BudgetsRepository>((ref) => BudgetsRepository(ref.watch(dioProvider)));
final budgetsProvider = FutureProvider<List<Budget>>((ref) => ref.watch(budgetsRepositoryProvider).list());
