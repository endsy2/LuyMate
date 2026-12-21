import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/categories/category_names.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/palette.dart';
import '../../../core/ui/category_avatar.dart';
import '../../../core/ui/trailing_amount.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/money_coin.dart';
import '../../../core/ui/ornament_header.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/network/api_exception.dart';
import '../../categories/data/categories_repository.dart';
import '../../offline/offline_cache.dart';
import '../../../app/refresh.dart';
import '../../transactions/application/history_controller.dart';
import '../../transactions/data/transactions_repository.dart';
import '../data/analytics_repository.dart';
import '../data/health_repository.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final health = ref.watch(apiHealthProvider);
    final daily = ref.watch(dailySummaryProvider);
    // Send entries saved offline once per launch; refresh totals if any went through.
    ref.listen(outboxSyncProvider, (_, next) {
      if ((next.value ?? 0) > 0) {
        invalidateMoneyViews(ref.invalidate);
      }
    });
    final theme = Theme.of(context);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(outboxServiceProvider).flush();
          ref.invalidate(outboxEntriesProvider);
          invalidateMoneyViews(ref.invalidate);
          await ref.read(dailySummaryProvider.future).catchError((_) => DailySummary.empty());
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            SafeArea(
              bottom: false,
              child: OrnamentHeader(
                title: l10n.appTitle,
                subtitle: l10n.homeGreeting,
                actions: [
                  IconButton(
                    tooltip: l10n.settings,
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () => context.push('/settings'),
                  ),
                ],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.todaySpending, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 10),
                    ...daily.when(
                      // Currencies are shown as separate coins, never added together.
                      data: (d) => [
                        Row(
                          children: [
                            for (final (i, currency) in [Currency.khr, Currency.usd].indexed) ...[
                              if (i > 0) const SizedBox(width: 12),
                              Expanded(
                                child: MoneyCoin(
                                  money: d.expense[currency]!,
                                  khmerDigits: khmer,
                                  label: currency == Currency.khr ? l10n.riel : l10n.dollar,
                                  textKey: ValueKey('today-${currency.code}'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                      loading: () => [const LinearProgressIndicator()],
                      error: (e, _) => [
                        EmptyState(
                          art: EmptyArt.offline,
                          message: apiErrorText(l10n, e),
                          action: OutlinedButton(
                            onPressed: () => ref.invalidate(dailySummaryProvider),
                            child: Text(l10n.retry),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Only worth a line when something is wrong (or still being checked).
            if (health.value != true)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: _ServerStatus(health: health),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _QuickAction(
                    icon: Icons.add_rounded,
                    label: l10n.addTransaction,
                    color: theme.colorScheme.primary,
                    onTap: () => context.push('/transactions/new'),
                  ),
                  _QuickAction(
                    icon: Icons.track_changes_rounded,
                    label: l10n.budgets,
                    color: context.luy.warn,
                    onTap: () => context.push('/budgets'),
                  ),
                  _QuickAction(
                    icon: Icons.local_florist_rounded,
                    label: l10n.goals,
                    color: theme.colorScheme.tertiary,
                    onTap: () => context.push('/goals'),
                  ),
                ],
              ),
            ),
            const _Recent(),
          ],
        ),
      ),
    );
  }
}

class _ServerStatus extends StatelessWidget {
  const _ServerStatus({required this.health});

  final AsyncValue<bool> health;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final luy = context.luy;
    final ok = health.value == true;
    return Row(
      children: [
        health.isLoading
            ? const SizedBox.square(dimension: 10, child: CircularProgressIndicator(strokeWidth: 2))
            : Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(shape: BoxShape.circle, color: ok ? luy.ok : luy.over),
              ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '${l10n.apiStatus} · ',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
        if (!health.isLoading) Text(ok ? l10n.apiOnline : l10n.apiOffline, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.12),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Flexible(child: Text(label, style: Theme.of(context).textTheme.labelLarge)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The three latest transactions, with a link to the full history.
class _Recent extends ConsumerWidget {
  const _Recent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final theme = Theme.of(context);
    final state = ref.watch(historyControllerProvider);
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    String name(Txn t) {
      final key = t.categoryKey;
      if (key == null) return t.note ?? '';
      return categories.where((c) => c.key == key).firstOrNull?.name(khmer: khmer) ?? categoryName(key, khmer: khmer);
    }

    final latest = state.items.take(3).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.recent, style: theme.textTheme.titleMedium)),
              TextButton(onPressed: () => context.go('/transactions'), child: Text(l10n.seeAll)),
            ],
          ),
          if (latest.isEmpty && state.error != null)
            // A failed load is not the same as "no transactions yet".
            EmptyState(art: EmptyArt.offline, message: apiErrorText(l10n, state.error!))
          else if (latest.isEmpty && state.loading)
            const SizedBox.shrink() // nothing to show yet; no endless animation
          else if (latest.isEmpty)
            EmptyState(key: const ValueKey('recent-empty'), art: EmptyArt.receipt, message: l10n.noTransactions)
          else
            Card(
              child: Column(
                children: [
                  for (final (i, t) in latest.indexed) ...[
                    if (i > 0) const Divider(height: 1, indent: 72),
                    ListTile(
                      key: ValueKey('recent-${t.id}'),
                      leading: CategoryAvatar(categoryKey: t.categoryKey),
                      title: Text(name(t)),
                      subtitle: t.note == null || t.categoryKey == null ? null : Text(t.note!, maxLines: 1),
                      trailing: TrailingAmount(
                        child: Text(
                          '${t.type == 'expense' ? '-' : '+'}${t.money.format(khmerDigits: khmer)}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: t.type == 'income' ? context.luy.ok : null,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      onTap: () => context.push('/transactions/edit', extra: t),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
