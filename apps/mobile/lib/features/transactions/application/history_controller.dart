import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/network/api_exception.dart';
import '../../offline/offline_cache.dart';
import '../data/transactions_repository.dart';

class HistoryState {
  const HistoryState({
    this.items = const [],
    this.cursor,
    this.done = false,
    this.loading = false,
    this.error,
    this.offline = false,
  });

  /// Showing the cached copy because the server could not be reached.
  final bool offline;
  final List<Txn> items;
  final String? cursor;
  final bool done;
  final bool loading;
  final ApiException? error;
}

/// Cursor-paged transaction history, newest first.
class HistoryController extends Notifier<HistoryState> {
  bool _inFlight = false;

  @override
  HistoryState build() {
    // Riverpod reuses this object after an invalidate, so a load from before must not block the new one.
    _inFlight = false;
    Future.microtask(loadMore);
    return const HistoryState(loading: true);
  }

  Future<void> loadMore() async {
    // This load's own ref: after an invalidate it is unmounted, while `ref` already points to the new one.
    final r = ref;
    final s = state;
    if (s.done || _inFlight) return;
    _inFlight = true;
    state = HistoryState(items: s.items, cursor: s.cursor, loading: true);
    try {
      // Below, `state.items` and not `s.items`: a row deleted while this page loaded must stay gone.
      final page = await r.read(transactionsRepositoryProvider).list(cursor: s.cursor);
      if (!r.mounted) return;
      if (s.cursor == null) await r.read(appDatabaseProvider).saveTransactions(page.items);
      if (!r.mounted) return;
      state = HistoryState(
        items: [...state.items, ...page.items],
        cursor: page.nextCursor,
        done: page.nextCursor == null,
      );
    } on NetworkException catch (e) {
      if (!r.mounted) return;
      final cached = state.items.isEmpty ? await r.read(appDatabaseProvider).transactions() : const <Txn>[];
      if (!r.mounted) return;
      state = cached.isEmpty
          ? HistoryState(items: state.items, cursor: s.cursor, error: e)
          : HistoryState(items: cached, done: true, offline: true);
    } on ApiException catch (e) {
      if (r.mounted) state = HistoryState(items: state.items, cursor: s.cursor, error: e);
    } finally {
      if (r.mounted) _inFlight = false;
    }
  }

  Future<void> delete(String id) async {
    final r = ref;
    await r.read(transactionsRepositoryProvider).delete(id);
    if (!r.mounted) return;
    state = HistoryState(
      items: [
        for (final t in state.items)
          if (t.id != id) t,
      ],
      cursor: state.cursor,
      done: state.done,
    );
  }
}

final historyControllerProvider = NotifierProvider<HistoryController, HistoryState>(HistoryController.new);
