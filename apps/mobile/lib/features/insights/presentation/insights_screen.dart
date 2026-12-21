import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/palette.dart';
import '../../../core/ui/category_avatar.dart';
import '../../../core/ui/trailing_amount.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/ornament_header.dart';
import '../../../l10n/app_localizations.dart';
import '../data/insights_repository.dart';

/// Monthly spending by category (one chart per currency) and this month vs last month (LM-082, LM-083).
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final monthly = ref.watch(monthlySummaryProvider(null));
    final compare = ref.watch(comparisonProvider);
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(monthlySummaryProvider)
            ..invalidate(comparisonProvider);
          await Future.wait<void>([
            ref.read(monthlySummaryProvider(null).future).then((_) {}, onError: (_) {}),
            ref.read(comparisonProvider.future).then((_) {}, onError: (_) {}),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            SafeArea(
              bottom: false,
              child: OrnamentHeader(title: l10n.insights, subtitle: l10n.byCategory),
            ),
            const SizedBox(height: 8),
            ...monthly.when(
              loading: () => [const LinearProgressIndicator()],
              error: (e, _) => [EmptyState(art: EmptyArt.offline, message: apiErrorText(l10n, e))],
              data: (m) => [
                for (final c in Currency.values)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: _CurrencyChart(currency: c, rows: m.categoriesIn(c), khmer: khmer),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Text(l10n.compareTitle, style: Theme.of(context).textTheme.titleLarge),
            ),
            ...compare.when(
              loading: () => [const LinearProgressIndicator()],
              error: (e, _) => [EmptyState(art: EmptyArt.offline, message: apiErrorText(l10n, e))],
              data: (cmp) => [
                for (final c in Currency.values)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: _CompareCard(
                      key: ValueKey('compare-${c.code}'),
                      current: cmp.current[c]!,
                      previous: cmp.previous[c]!,
                      difference: cmp.difference[c]!,
                      khmer: khmer,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Pie chart + legend for one currency. Values are drawn proportionally; amounts shown are exact minor units.
class _CurrencyChart extends StatelessWidget {
  const _CurrencyChart({required this.currency, required this.rows, required this.khmer});
  final Currency currency;
  final List<CategoryTotal> rows;
  final bool khmer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = currency == Currency.khr ? context.luy.coinKhr : context.luy.coinUsd;
    // Only amounts of this one currency are summed.
    final total = rows.fold(Money(0, currency), (sum, r) => sum + r.total);
    return Card(
      key: ValueKey('chart-${currency.code}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // A pill that wraps its own width; at large text it may wrap instead of overflowing.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(20)),
              child: Text(
                currency == Currency.khr ? '${l10n.riel} ៛' : '${l10n.dollar} \$',
                style: theme.textTheme.labelLarge,
              ),
            ),
            if (rows.isEmpty)
              EmptyState(art: EmptyArt.chart, message: l10n.noSpending)
            else ...[
              SizedBox(
                height: 200,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 62,
                        sections: [
                          for (final r in rows)
                            PieChartSectionData(
                              value: r.total.minor.toDouble(),
                              color: categoryStyle(r.categoryKey).$2,
                              title: '',
                              radius: 26,
                            ),
                        ],
                      ),
                    ),
                    // The month's total in the hole of the donut (one category would only repeat its row).
                    if (rows.length > 1)
                      SizedBox(
                        width: 110,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            total.format(khmerDigits: khmer),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              for (final r in rows)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CategoryAvatar(categoryKey: r.categoryKey, size: 34),
                  title: Text(khmer ? r.nameKm : r.nameEn),
                  trailing: TrailingAmount(
                    child: Text(r.total.format(khmerDigits: khmer), style: theme.textTheme.titleSmall),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// This month against last month in one currency, with an arrow chip for the change.
class _CompareCard extends StatelessWidget {
  const _CompareCard({
    super.key,
    required this.current,
    required this.previous,
    required this.difference,
    required this.khmer,
  });

  final Money current;
  final Money previous;
  final Money difference;
  final bool khmer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final luy = context.luy;
    final up = difference.minor > 0;
    final color = up ? luy.over : luy.ok; // spending more is the warning case
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${l10n.thisMonth}: ${current.format(khmerDigits: khmer)}', style: theme.textTheme.titleMedium),
                  Text(
                    '${l10n.lastMonth}: ${previous.format(khmerDigits: khmer)}',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // The chip may shrink its amount; it never pushes the month labels off screen.
            Flexible(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(up ? Icons.trending_up_rounded : Icons.trending_down_rounded, color: color, size: 18),
                    const SizedBox(width: 4),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${up ? '+' : ''}${difference.format(khmerDigits: khmer)}',
                          style: theme.textTheme.labelLarge?.copyWith(color: color),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
