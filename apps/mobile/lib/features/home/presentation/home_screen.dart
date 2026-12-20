import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/money/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/network/api_exception.dart';
import '../../offline/offline_cache.dart';
import '../../../app/refresh.dart';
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
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            tooltip: l10n.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(outboxServiceProvider).flush();
          ref.invalidate(outboxEntriesProvider);
          invalidateMoneyViews(ref.invalidate);
          await ref.read(dailySummaryProvider.future).catchError((_) => DailySummary.empty());
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.homeGreeting, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.todaySpending, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    ...daily.when(
                      // Currencies are listed separately, never added together.
                      data: (d) => [
                        for (final currency in Currency.values)
                          Text(
                            d.expense[currency]!.format(khmerDigits: khmer),
                            key: ValueKey('today-${currency.code}'),
                            style: theme.textTheme.headlineSmall,
                          ),
                      ],
                      loading: () => [const LinearProgressIndicator()],
                      error: (e, _) => [
                        Text(apiErrorText(l10n, e), style: TextStyle(color: theme.colorScheme.error)),
                        TextButton(onPressed: () => ref.invalidate(dailySummaryProvider), child: Text(l10n.retry)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.cloud_outlined),
              title: Text(l10n.apiStatus),
              trailing: health.when(
                data: (ok) => Text(ok ? l10n.apiOnline : l10n.apiOffline),
                loading: () => const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                error: (_, _) => Text(l10n.apiOffline),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (path, icon, label) in [
                  ('/transactions/new', Icons.add, l10n.addTransaction),
                  ('/transactions', Icons.receipt_long_outlined, l10n.history),
                  ('/wallets', Icons.account_balance_wallet_outlined, l10n.wallets),
                  ('/insights', Icons.pie_chart_outline, l10n.insights),
                  ('/budgets', Icons.track_changes_outlined, l10n.budgets),
                  ('/goals', Icons.savings_outlined, l10n.goals),
                ])
                  ActionChip(avatar: Icon(icon), label: Text(label), onPressed: () => context.push(path)),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const ValueKey('open-assistant'),
              icon: const Icon(Icons.mic_none),
              label: Text(l10n.openAssistant),
              onPressed: () => context.push('/assistant'),
            ),
          ],
        ),
      ),
    );
  }
}
