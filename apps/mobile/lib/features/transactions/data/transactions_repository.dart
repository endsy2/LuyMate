import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

class Txn {
  const Txn({
    required this.id,
    required this.walletId,
    required this.type,
    required this.money,
    required this.categoryKey,
    required this.localDate,
    this.note,
    this.source = 'manual',
  });
  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
    id: j['id'] as String,
    walletId: j['walletId'] as String,
    type: j['type'] as String,
    money: Money(j['amountMinor'] as int, Currency.fromCode(j['currency'] as String)),
    categoryKey: j['categoryKey'] as String?,
    localDate: j['localDate'] as String,
    note: j['note'] as String?,
    source: j['source'] as String? ?? 'manual',
  );
  final String id;
  final String walletId;

  /// "expense" or "income".
  final String type;
  final Money money;
  final String? categoryKey;
  final String localDate;
  final String? note;
  final String source;
}

/// Fields of a manual create or edit. Amounts are integer minor units.
class TxnInput {
  const TxnInput({
    required this.walletId,
    required this.type,
    required this.money,
    required this.categoryKey,
    required this.localDate,
    this.note,
  });
  final String walletId;
  final String type;
  final Money money;
  final String categoryKey;
  final String localDate;
  final String? note;

  Map<String, Object?> toJson() => {
    'walletId': walletId,
    'type': type,
    'amountMinor': money.minor,
    'currency': money.currency.code,
    'categoryKey': categoryKey,
    'localDate': localDate,
    'note': note,
  };
}

class TxnPage {
  const TxnPage(this.items, this.nextCursor);
  final List<Txn> items;
  final String? nextCursor;
}

class TransactionsRepository {
  TransactionsRepository(this._dio);
  final Dio _dio;

  Future<TxnPage> list({String? cursor, String? walletId, int limit = 50}) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/transactions',
      queryParameters: {'cursor': ?cursor, 'walletId': ?walletId, 'limit': limit},
    );
    final body = res.data!;
    return TxnPage([
      for (final t in body['items'] as List) Txn.fromJson(t as Map<String, dynamic>),
    ], body['nextCursor'] as String?);
  });

  /// Idempotent: retrying with the same [clientId] never creates a second row.
  Future<Txn> create(TxnInput input, {required String clientId}) => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/transactions',
      data: {'clientId': clientId, ...input.toJson()},
    );
    return Txn.fromJson(res.data!);
  });

  Future<Txn> update(String id, TxnInput input) => guardApi(() async {
    final res = await _dio.patch<Map<String, dynamic>>('/api/v1/transactions/$id', data: input.toJson());
    return Txn.fromJson(res.data!);
  });

  Future<void> delete(String id) => guardApi(() => _dio.delete<void>('/api/v1/transactions/$id'));
}

final transactionsRepositoryProvider = Provider<TransactionsRepository>(
  (ref) => TransactionsRepository(ref.watch(dioProvider)),
);
