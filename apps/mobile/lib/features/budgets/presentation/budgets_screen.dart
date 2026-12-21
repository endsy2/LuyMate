import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/ornament_app_bar.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/palette.dart';
import '../../../core/ui/category_avatar.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/progress_ring.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/data/categories_repository.dart';
import '../../categories/presentation/category_picker.dart';
import '../../transactions/presentation/transaction_form_screen.dart';
import '../data/budgets_repository.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final budgets = ref.watch(budgetsProvider);
    return Scaffold(
      appBar: OrnamentAppBar(title: Text(l10n.budgets)),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(l10n.newBudget),
        onPressed: () => showDialog<void>(context: context, builder: (_) => const BudgetDialog()),
      ),
      body: budgets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(apiErrorText(l10n, e))),
        data: (all) => all.isEmpty
            ? Center(
                child: EmptyState(art: EmptyArt.chart, message: l10n.noBudgets),
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(budgetsProvider.future),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  children: [
                    for (final b in all)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: BudgetTile(budget: b),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// One budget: progress in its own currency; near (≥ 80 %) and over (≥ 100 %) use colour, an icon and words.
class BudgetTile extends ConsumerWidget {
  const BudgetTile({super.key, required this.budget});
  final Budget budget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final luy = context.luy;
    final theme = Theme.of(context);
    final b = budget;
    final (color, icon, status) = switch (b.level) {
      BudgetLevel.over => (luy.over, Icons.error, l10n.overBudget),
      BudgetLevel.near => (luy.warn, Icons.warning_amber, l10n.nearBudget),
      BudgetLevel.ok => (luy.ok, Icons.check_circle_outline, l10n.withinBudget),
    };
    final pct = khmer ? toKhmerDigits('${b.percentUsed}') : '${b.percentUsed}';
    final remaining = Money(b.limit.minor - b.spent.minor, b.limit.currency);
    return Card(
      key: ValueKey('budget-${b.id}'),
      color: b.level == BudgetLevel.over ? luy.over.withValues(alpha: 0.08) : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Semantics(
          label: '${khmer ? b.nameKm : b.nameEn}: $status, $pct%',
          child: Row(
            children: [
              // The ring shows the share used; the level (and its colour) comes from the budget itself.
              ProgressRing(
                value: b.percentUsed / 100,
                color: color,
                size: 76,
                center: Text('$pct%', style: theme.textTheme.titleMedium),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CategoryAvatar(categoryKey: b.categoryKey, size: 28),
                        const SizedBox(width: 8),
                        Expanded(child: Text(khmer ? b.nameKm : b.nameEn, style: theme.textTheme.titleMedium)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(icon, color: color, size: 18),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            status,
                            key: ValueKey('budget-status-${b.id}'),
                            style: theme.textTheme.labelLarge?.copyWith(color: color),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      l10n.spentOfLimit(b.spent.format(khmerDigits: khmer), b.limit.format(khmerDigits: khmer)),
                      key: ValueKey('budget-amounts-${b.id}'),
                    ),
                    Text(
                      b.level == BudgetLevel.over
                          ? l10n.overBy(Money(-remaining.minor, remaining.currency).format(khmerDigits: khmer))
                          : l10n.remainingAmount(remaining.format(khmerDigits: khmer)),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BudgetDialog extends ConsumerStatefulWidget {
  const BudgetDialog({super.key});

  @override
  ConsumerState<BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends ConsumerState<BudgetDialog> {
  final _limit = TextEditingController();
  Category? _category;
  Currency _currency = Currency.khr;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _limit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final minor = Money.parseMinor(_limit.text, _currency);
    if (_category == null) return setState(() => _error = l10n.chooseCategory);
    if (minor == null) {
      return setState(() => _error = _currency == Currency.khr ? l10n.invalidAmountKhr : l10n.invalidAmount);
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(budgetsRepositoryProvider)
          .put(categoryKey: _category!.key, limit: Money(minor, _currency), month: phnomPenhToday().substring(0, 7));
      ref.invalidate(budgetsProvider);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = apiErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    return AlertDialog(
      title: Text(l10n.newBudget),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.category),
            subtitle: Text(_category?.name(khmer: khmer) ?? l10n.chooseCategory),
            onTap: () async {
              final c = await showCategoryPicker(context, kind: 'expense');
              if (c != null) setState(() => _category = c);
            },
          ),
          SegmentedButton<Currency>(
            segments: [
              ButtonSegment(value: Currency.khr, label: Text('${l10n.riel} ៛')),
              ButtonSegment(value: Currency.usd, label: Text('${l10n.dollar} \$')),
            ],
            selected: {_currency},
            onSelectionChanged: (s) => setState(() => _currency = s.first),
          ),
          TextField(
            controller: _limit,
            keyboardType: TextInputType.numberWithOptions(decimal: _currency == Currency.usd),
            decoration: InputDecoration(labelText: l10n.monthlyLimit, suffixText: _currency.symbol, errorText: _error),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
      ],
    );
  }
}
