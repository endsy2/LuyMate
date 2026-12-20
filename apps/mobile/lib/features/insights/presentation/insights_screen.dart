import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../l10n/app_localizations.dart';
import '../data/insights_repository.dart';

const _palette = [
  Color(0xFF00796B),
  Color(0xFFEF6C00),
  Color(0xFF3949AB),
  Color(0xFFC2185B),
  Color(0xFF7CB342),
  Color(0xFF6D4C41),
  Color(0xFF00ACC1),
  Color(0xFF8E24AA),
];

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
      appBar: AppBar(title: Text(l10n.insights)),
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
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.byCategory, style: Theme.of(context).textTheme.titleLarge),
            ...monthly.when(
              loading: () => [const LinearProgressIndicator()],
              error: (e, _) => [Text(apiErrorText(l10n, e))],
              data: (m) => [
                for (final c in Currency.values) _CurrencyChart(currency: c, rows: m.categoriesIn(c), khmer: khmer),
              ],
            ),
            const SizedBox(height: 24),
            Text(l10n.compareTitle, style: Theme.of(context).textTheme.titleLarge),
            ...compare.when(
              loading: () => [const LinearProgressIndicator()],
              error: (e, _) => [Text(apiErrorText(l10n, e))],
              data: (cmp) => [
                for (final c in Currency.values)
                  Card(
                    key: ValueKey('compare-${c.code}'),
                    child: ListTile(
                      title: Text('${l10n.thisMonth}: ${cmp.current[c]!.format(khmerDigits: khmer)}'),
                      subtitle: Text('${l10n.lastMonth}: ${cmp.previous[c]!.format(khmerDigits: khmer)}'),
                      trailing: Text(
                        '${cmp.difference[c]!.minor > 0 ? '+' : ''}${cmp.difference[c]!.format(khmerDigits: khmer)}',
                        style: TextStyle(
                          color: cmp.difference[c]!.minor > 0 ? Theme.of(context).colorScheme.error : null,
                        ),
                      ),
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
    return Card(
      key: ValueKey('chart-${currency.code}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(currency == Currency.khr ? '${l10n.riel} ៛' : '${l10n.dollar} \$'),
            if (rows.isEmpty)
              Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(l10n.noSpending))
            else ...[
              SizedBox(
                height: 180,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 36,
                    sections: [
                      for (final (i, r) in rows.indexed)
                        PieChartSectionData(
                          value: r.total.minor.toDouble(),
                          color: _palette[i % _palette.length],
                          title: '',
                          radius: 50,
                        ),
                    ],
                  ),
                ),
              ),
              for (final (i, r) in rows.indexed)
                ListTile(
                  dense: true,
                  leading: CircleAvatar(radius: 6, backgroundColor: _palette[i % _palette.length]),
                  title: Text(khmer ? r.nameKm : r.nameEn),
                  trailing: Text(r.total.format(khmerDigits: khmer)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
