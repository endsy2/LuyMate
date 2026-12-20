import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/money/money.dart';
import '../../core/network/api_exception.dart';
import '../transactions/data/transactions_repository.dart';
import '../wallets/data/wallets_repository.dart';

/// Read cache (LM-120): every successful load is saved; a network failure falls back to the last copy.
extension OfflineCache on AppDatabase {
  Future<void> saveWallets(List<Wallet> wallets) => transaction(() async {
    await delete(cachedWallets).go();
    for (final (i, w) in wallets.indexed) {
      await into(cachedWallets).insert(
        CachedWalletsCompanion.insert(
          id: w.id,
          name: w.name,
          currency: w.currency.code,
          balanceMinor: w.balance.minor,
          archived: w.archived,
          position: i,
        ),
      );
    }
  });

  Future<List<Wallet>> wallets() async => [
    for (final r in await (select(cachedWallets)..orderBy([(t) => OrderingTerm(expression: t.position)])).get())
      Wallet(
        id: r.id,
        name: r.name,
        balance: Money(r.balanceMinor, Currency.fromCode(r.currency)),
        archived: r.archived,
      ),
  ];

  /// Keeps the newest page of history.
  Future<void> saveTransactions(List<Txn> items) => transaction(() async {
    await delete(cachedTransactions).go();
    for (final (i, t) in items.indexed) {
      await into(cachedTransactions).insert(
        CachedTransactionsCompanion.insert(
          id: t.id,
          walletId: t.walletId,
          type: t.type,
          amountMinor: t.money.minor,
          currency: t.money.currency.code,
          categoryKey: Value(t.categoryKey),
          localDate: t.localDate,
          note: Value(t.note),
          source: t.source,
          position: i,
        ),
      );
    }
  });

  Future<List<Txn>> transactions() async => [
    for (final r in await (select(cachedTransactions)..orderBy([(t) => OrderingTerm(expression: t.position)])).get())
      Txn(
        id: r.id,
        walletId: r.walletId,
        type: r.type,
        money: Money(r.amountMinor, Currency.fromCode(r.currency)),
        categoryKey: r.categoryKey,
        localDate: r.localDate,
        note: r.note,
        source: r.source,
      ),
  ];
}

/// Runs [load]; caches the result; on a network error returns the cached copy (or rethrows if none).
Future<T> cachedLoad<T>({
  required Future<T> Function() load,
  required Future<void> Function(T value) save,
  required Future<T?> Function() cached,
}) async {
  try {
    final value = await load();
    await save(value);
    return value;
  } on NetworkException {
    final c = await cached();
    if (c == null) rethrow;
    return c;
  }
}

// ---------------------------------------------------------------------------
// Outbox (LM-121)
// ---------------------------------------------------------------------------

class OutboxEntry {
  const OutboxEntry(this.clientId, this.input, this.failedCode);
  final String clientId;
  final TxnInput input;
  final String? failedCode;
}

TxnInput _inputFromJson(Map<String, dynamic> j) => TxnInput(
  walletId: j['walletId'] as String,
  type: j['type'] as String,
  money: Money(j['amountMinor'] as int, Currency.fromCode(j['currency'] as String)),
  categoryKey: j['categoryKey'] as String,
  localDate: j['localDate'] as String,
  note: j['note'] as String?,
);

class OutboxService {
  OutboxService(this._db, this._repo);
  final AppDatabase _db;
  final TransactionsRepository _repo;
  Future<int>? _flushing;

  Future<void> enqueue(TxnInput input, {required String clientId}) => _db
      .into(_db.outbox)
      .insertOnConflictUpdate(
        OutboxCompanion.insert(
          clientId: clientId,
          payload: jsonEncode(input.toJson()),
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );

  Future<List<OutboxEntry>> entries() async => [
    for (final r in await (_db.select(_db.outbox)..orderBy([(t) => OrderingTerm(expression: t.createdAt)])).get())
      OutboxEntry(r.clientId, _inputFromJson(jsonDecode(r.payload) as Map<String, dynamic>), r.failedCode),
  ];

  /// Sends waiting entries in order. Safe to call often: one flush at a time, and the server dedupes by clientId.
  /// Returns how many were saved. Stops at the first network error; a server refusal is kept as a conflict.
  Future<int> flush() {
    if (_suspended) return Future.value(0);
    return _flushing ??= _flush().whenComplete(() => _flushing = null);
  }

  bool _suspended = false;

  /// Stops syncing while the account is being deleted: waits for a running flush, then refuses new ones, so a sync can
  /// never sign the device up again in the middle of deleting the account.
  Future<void> suspend() async {
    _suspended = true;
    await _flushing;
  }

  /// Syncs again: the deletion did not go through, so waiting entries still belong to this account.
  void resume() => _suspended = false;

  Future<int> _flush() async {
    var sent = 0;
    for (final e in await entries()) {
      if (e.failedCode != null) continue;
      try {
        await _repo.create(e.input, clientId: e.clientId);
        await (_db.delete(_db.outbox)..where((t) => t.clientId.equals(e.clientId))).go();
        sent++;
      } on ApiException catch (err) {
        // A definite refusal (4xx such as 400/404/409) is a conflict for the user to resolve.
        // Anything else (offline, 5xx, auth, a bad response) is temporary: stop and retry later.
        final refused = err is ServerException && err.status >= 400 && err.status < 500 && err.status != 429;
        if (!refused) break;
        final code = err.code;
        await (_db.update(
          _db.outbox,
        )..where((t) => t.clientId.equals(e.clientId))).write(OutboxCompanion(failedCode: Value(code)));
      }
    }
    return sent;
  }

  Future<void> discard(String clientId) => (_db.delete(_db.outbox)..where((t) => t.clientId.equals(clientId))).go();
}

final outboxServiceProvider = Provider<OutboxService>(
  (ref) => OutboxService(ref.watch(appDatabaseProvider), ref.watch(transactionsRepositoryProvider)),
);

final outboxEntriesProvider = FutureProvider<List<OutboxEntry>>((ref) => ref.watch(outboxServiceProvider).entries());

/// Sends pending offline entries; run at start-up and on refresh. Refreshes totals when something was sent.
final outboxSyncProvider = FutureProvider<int>((ref) async {
  final sent = await ref.watch(outboxServiceProvider).flush();
  ref.invalidate(outboxEntriesProvider);
  return sent;
});
