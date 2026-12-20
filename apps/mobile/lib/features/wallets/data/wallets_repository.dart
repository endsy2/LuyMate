import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../offline/offline_cache.dart';

class Wallet {
  const Wallet({required this.id, required this.name, required this.balance, required this.archived});
  factory Wallet.fromJson(Map<String, dynamic> j) {
    final currency = Currency.fromCode(j['currency'] as String);
    return Wallet(
      id: j['id'] as String,
      name: j['name'] as String,
      balance: Money(j['balanceMinor'] as int, currency),
      archived: j['archived'] as bool? ?? false,
    );
  }
  final String id;
  final String name;

  /// In the wallet's own currency; wallets of different currencies are never summed.
  final Money balance;
  final bool archived;
  Currency get currency => balance.currency;
}

class WalletsRepository {
  WalletsRepository(this._dio);
  final Dio _dio;

  Future<List<Wallet>> list() => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/v1/wallets');
    return [for (final w in res.data!['wallets'] as List) Wallet.fromJson(w as Map<String, dynamic>)];
  });

  Future<Wallet> create({required String name, required Currency currency, required int openingBalanceMinor}) =>
      guardApi(() async {
        final res = await _dio.post<Map<String, dynamic>>(
          '/api/v1/wallets',
          data: {'name': name, 'currency': currency.code, 'openingBalanceMinor': openingBalanceMinor},
        );
        return Wallet.fromJson(res.data!);
      });

  Future<Wallet> update(String id, {String? name, bool? archived}) => guardApi(() async {
    final res = await _dio.patch<Map<String, dynamic>>(
      '/api/v1/wallets/$id',
      data: {'name': ?name, 'archived': ?archived},
    );
    return Wallet.fromJson(res.data!);
  });
}

final walletsRepositoryProvider = Provider<WalletsRepository>((ref) => WalletsRepository(ref.watch(dioProvider)));

/// Wallets, falling back to the offline cache when the server is unreachable (LM-120).
final walletsProvider = FutureProvider<List<Wallet>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return cachedLoad(
    load: ref.watch(walletsRepositoryProvider).list,
    save: db.saveWallets,
    cached: () async {
      final w = await db.wallets();
      return w.isEmpty ? null : w;
    },
  );
});
