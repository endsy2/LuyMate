import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/ornament_app_bar.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/palette.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/lotus.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/auth_service.dart';
import '../../wallets/data/wallets_repository.dart';
import '../data/goals_repository.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final goals = ref.watch(goalsProvider);
    return Scaffold(
      appBar: OrnamentAppBar(title: Text(l10n.goals)),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(l10n.newGoal),
        onPressed: () => showDialog<void>(context: context, builder: (_) => const _GoalDialog()),
      ),
      body: goals.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(apiErrorText(l10n, e))),
        data: (all) => all.isEmpty
            ? Center(
                child: EmptyState(art: EmptyArt.lotus, message: l10n.noGoals),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [for (final g in all) _GoalCard(goal: g, khmer: khmer)],
              ),
      ),
    );
  }
}

/// One goal: a lotus that blooms as the savings grow.
class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal, required this.khmer});
  final SavingsGoal goal;
  final bool khmer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final g = goal;
    final done = g.percent >= 100;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        key: ValueKey('goal-${g.id}'),
        color: done ? theme.colorScheme.tertiary.withValues(alpha: 0.10) : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Lotus(progress: g.percent / 100, size: 84),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.name, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: g.percent / 100,
                      minHeight: 6,
                      color: theme.colorScheme.tertiary,
                      borderRadius: BorderRadius.circular(3),
                      semanticsLabel: g.name,
                      // Flutter requires a numeric value here; the label above carries the Khmer text.
                      semanticsValue: '${g.percent}%',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.savedOfTarget(g.saved.format(khmerDigits: khmer), g.target.format(khmerDigits: khmer)),
                      key: ValueKey('goal-amounts-${g.id}'),
                    ),
                    if (done)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          l10n.goalReached,
                          style: theme.textTheme.labelLarge?.copyWith(color: context.luy.ok),
                        ),
                      ),
                    if (!done)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          icon: const Icon(Icons.savings_rounded),
                          label: Text(l10n.contribute),
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (_) => _ContributeDialog(goal: g),
                          ),
                        ),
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

class _GoalDialog extends ConsumerStatefulWidget {
  const _GoalDialog();

  @override
  ConsumerState<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends ConsumerState<_GoalDialog> {
  final _name = TextEditingController();
  final _target = TextEditingController();
  Currency _currency = Currency.usd;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    final minor = Money.parseMinor(_target.text, _currency);
    if (name.isEmpty || name.length > 40) return setState(() => _error = l10n.nameRequired);
    if (minor == null) {
      return setState(() => _error = _currency == Currency.khr ? l10n.invalidAmountKhr : l10n.invalidAmount);
    }
    setState(() => _saving = true);
    try {
      await ref.read(goalsRepositoryProvider).create(name: name, target: Money(minor, _currency));
      ref.invalidate(goalsProvider);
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
    return AlertDialog(
      title: Text(l10n.newGoal),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            decoration: InputDecoration(labelText: l10n.goalName),
          ),
          const SizedBox(height: 12),
          SegmentedButton<Currency>(
            segments: [
              ButtonSegment(value: Currency.khr, label: Text('${l10n.riel} ៛')),
              ButtonSegment(value: Currency.usd, label: Text('${l10n.dollar} \$')),
            ],
            selected: {_currency},
            onSelectionChanged: (s) => setState(() => _currency = s.first),
          ),
          TextField(
            controller: _target,
            keyboardType: TextInputType.numberWithOptions(decimal: _currency == Currency.usd),
            decoration: InputDecoration(labelText: l10n.target, suffixText: _currency.symbol, errorText: _error),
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

class _ContributeDialog extends ConsumerStatefulWidget {
  const _ContributeDialog({required this.goal});
  final SavingsGoal goal;

  @override
  ConsumerState<_ContributeDialog> createState() => _ContributeDialogState();
}

class _ContributeDialogState extends ConsumerState<_ContributeDialog> {
  final _amount = TextEditingController();
  final _clientId = uuidV4();
  String? _walletId;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final minor = Money.parseMinor(_amount.text, widget.goal.currency);
    if (_walletId == null || minor == null) return setState(() => _error = l10n.invalidAmount);
    setState(() => _saving = true);
    try {
      await ref
          .read(goalsRepositoryProvider)
          .contribute(widget.goal.id, walletId: _walletId!, amountMinor: minor, clientId: _clientId);
      ref.invalidate(goalsProvider);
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
    // Only wallets in the goal's currency: no conversion.
    final wallets = (ref.watch(walletsProvider).value ?? const <Wallet>[])
        .where((w) => !w.archived && w.currency == widget.goal.currency)
        .toList();
    _walletId ??= wallets.firstOrNull?.id;
    return AlertDialog(
      title: Text(l10n.contribute),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _walletId,
            decoration: InputDecoration(labelText: l10n.wallet),
            items: [for (final w in wallets) DropdownMenuItem(value: w.id, child: Text(w.name))],
            onChanged: (v) => setState(() => _walletId = v),
          ),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.numberWithOptions(decimal: widget.goal.currency == Currency.usd),
            decoration: InputDecoration(
              labelText: l10n.amount,
              suffixText: widget.goal.currency.symbol,
              errorText: _error,
            ),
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
