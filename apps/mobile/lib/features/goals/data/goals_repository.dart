import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

class SavingsGoal {
  const SavingsGoal({required this.id, required this.name, required this.target, required this.saved, this.targetDate});
  factory SavingsGoal.fromJson(Map<String, dynamic> j) {
    final c = Currency.fromCode(j['currency'] as String);
    return SavingsGoal(
      id: j['id'] as String,
      name: j['name'] as String,
      target: Money(j['targetMinor'] as int, c),
      saved: Money(j['savedMinor'] as int, c),
      targetDate: j['targetDate'] as String?,
    );
  }
  final String id;
  final String name;
  final Money target;
  final Money saved;
  final String? targetDate;
  Currency get currency => target.currency;
  int get percent => target.minor == 0 ? 0 : (saved.minor * 100 ~/ target.minor).clamp(0, 100);
}

class GoalsRepository {
  GoalsRepository(this._dio);
  final Dio _dio;

  Future<List<SavingsGoal>> list() => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/v1/savings-goals');
    return [for (final g in res.data!['goals'] as List) SavingsGoal.fromJson(g as Map<String, dynamic>)];
  });

  Future<SavingsGoal> create({required String name, required Money target, String? targetDate}) => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/savings-goals',
      data: {'name': name, 'currency': target.currency.code, 'targetMinor': target.minor, 'targetDate': ?targetDate},
    );
    return SavingsGoal.fromJson(res.data!);
  });

  /// Idempotent on [clientId].
  Future<SavingsGoal> contribute(
    String goalId, {
    required String walletId,
    required int amountMinor,
    required String clientId,
  }) => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/savings-goals/$goalId/contributions',
      data: {'clientId': clientId, 'walletId': walletId, 'amountMinor': amountMinor},
    );
    return SavingsGoal.fromJson(res.data!);
  });
}

final goalsRepositoryProvider = Provider<GoalsRepository>((ref) => GoalsRepository(ref.watch(dioProvider)));
final goalsProvider = FutureProvider<List<SavingsGoal>>((ref) => ref.watch(goalsRepositoryProvider).list());
