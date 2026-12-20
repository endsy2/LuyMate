import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/categories/category_names.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/data/categories_repository.dart';
import '../../../app/refresh.dart';
import '../../budgets/data/budgets_repository.dart';
import '../../home/data/analytics_repository.dart';
import '../../insights/data/insights_repository.dart';
import '../../offline/offline_cache.dart';
import '../../wallets/data/wallets_repository.dart';
import '../application/history_controller.dart';
import '../data/transactions_repository.dart';

/// Expense totals of one day, per currency. Currencies are never added together.
Map<Currency, Money> dayExpenseTotals(Iterable<Txn> items) {
  final totals = <Currency, Money>{};
  for (final t in items.where((t) => t.type == 'expense')) {
    totals[t.money.currency] = (totals[t.money.currency] ?? Money(0, t.money.currency)) + t.money;
  }
  return totals;
}

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) ref.read(historyControllerProvider.notifier).loadMore();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Asks first, then deletes. Returns whether the transaction was deleted.
  Future<bool> _confirmDelete(Txn t) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteTransaction),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.delete)),
        ],
      ),
    );
    if (ok != true || !mounted) return false;
    try {
      await ref.read(historyControllerProvider.notifier).delete(t.id);
      if (!mounted) return true;
      for (final p in [dailySummaryProvider, walletsProvider, budgetsProvider, comparisonProvider]) {
        ref.invalidate(p);
      }
      ref.invalidate(monthlySummaryProvider);
      return true;
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorText(l10n, e))));
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final state = ref.watch(historyControllerProvider);
    // A short first page cannot be scrolled, so keep loading until the list fills the screen or runs out.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || state.done || state.loading || state.error != null || !_scroll.hasClients) return;
      if (_scroll.position.maxScrollExtent <= 0) ref.read(historyControllerProvider.notifier).loadMore();
    });
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    String catName(String? key) => key == null
        ? ''
        : categories.where((c) => c.key == key).firstOrNull?.name(khmer: khmer) ?? categoryName(key, khmer: khmer);

    // Group by local day, keeping server order (newest first).
    final days = <String, List<Txn>>{};
    for (final t in state.items) {
      (days[t.localDate] ??= []).add(t);
    }
    final children = <Widget>[];
    for (final MapEntry(key: day, value: items) in days.entries) {
      final totals = dayExpenseTotals(items);
      children.add(
        ListTile(
          key: ValueKey('day-$day'),
          tileColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          title: Text(khmer ? toKhmerDigits(day) : day),
          trailing: Text(
            [for (final m in totals.values) m.format(khmerDigits: khmer)].join(' · '),
            key: ValueKey('day-total-$day'),
          ),
        ),
      );
      for (final t in items) {
        children.add(
          Dismissible(
            key: ValueKey('tx-${t.id}'),
            direction: DismissDirection.endToStart,
            background: Container(
              color: Theme.of(context).colorScheme.errorContainer,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 16),
              child: const Icon(Icons.delete_outline),
            ),
            confirmDismiss: (_) => _confirmDelete(t),
            // Swiping is not possible with a screen reader: offer "Delete" as a named action, and a long press.
            child: Semantics(
              customSemanticsActions: {CustomSemanticsAction(label: l10n.delete): () => _confirmDelete(t)},
              child: ListTile(
                title: Text(catName(t.categoryKey)),
                subtitle: t.note == null ? null : Text(t.note!),
                trailing: Text(
                  '${t.type == 'expense' ? '-' : '+'}${t.money.format(khmerDigits: khmer)}',
                  style: TextStyle(color: t.type == 'income' ? Colors.green.shade700 : null),
                ),
                onTap: () => context.push('/transactions/edit', extra: t),
                onLongPress: () => _confirmDelete(t),
              ),
            ),
          ),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.history)),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.addTransaction,
        onPressed: () => context.push('/transactions/new'),
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(outboxServiceProvider).flush();
          ref.invalidate(outboxEntriesProvider);
          invalidateMoneyViews(ref.invalidate);
        },
        child: state.items.isEmpty && !state.loading
            ? ListView(
                children: [
                  const _SyncBanner(),
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      state.error == null ? l10n.noTransactions : apiErrorText(l10n, state.error!),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              )
            : ListView(
                controller: _scroll,
                children: [
                  const _SyncBanner(),
                  if (state.offline) ListTile(leading: const Icon(Icons.cloud_off), title: Text(l10n.offlineCached)),
                  ...children,
                  if (state.loading)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Entries saved offline: how many are waiting, and any the server refused (with a way to discard them).
class _SyncBanner extends ConsumerWidget {
  const _SyncBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final entries = ref.watch(outboxEntriesProvider).value ?? const <OutboxEntry>[];
    final waiting = entries.where((e) => e.failedCode == null).length;
    return Column(
      children: [
        if (waiting > 0)
          ListTile(
            key: const ValueKey('sync-pending'),
            leading: const Icon(Icons.sync),
            title: Text(l10n.pendingSync(khmer ? toKhmerDigits('$waiting') : '$waiting')),
          ),
        for (final e in entries.where((e) => e.failedCode != null))
          ListTile(
            key: ValueKey('sync-conflict-${e.clientId}'),
            leading: Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error),
            title: Text(e.input.money.format(khmerDigits: khmer)),
            subtitle: Text(l10n.syncConflict(apiErrorText(l10n, ServerException(e.failedCode!, 400)))),
            trailing: TextButton(
              onPressed: () async {
                await ref.read(outboxServiceProvider).discard(e.clientId);
                ref.invalidate(outboxEntriesProvider);
              },
              child: Text(l10n.discard),
            ),
          ),
      ],
    );
  }
}
