import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/ornament_app_bar.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/palette.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/kbach_painter.dart';
import '../../../l10n/app_localizations.dart';
import '../data/wallets_repository.dart';

/// Validates a wallet form. Returns a localized error, or null when valid.
String? validateWallet(
  AppLocalizations l10n, {
  required String name,
  required String opening,
  required Currency currency,
}) {
  final n = name.trim();
  if (n.isEmpty || n.length > 40) return l10n.nameRequired;
  if (opening.trim().isEmpty || opening.trim() == '0') return null;
  if (Money.parseMinor(opening, currency) == null) return l10n.invalidOpeningBalance;
  return null;
}

class WalletsScreen extends ConsumerWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final wallets = ref.watch(walletsProvider);
    return Scaffold(
      appBar: OrnamentAppBar(title: Text(l10n.wallets)),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(l10n.newWallet),
        onPressed: () => showDialog<void>(context: context, builder: (_) => const WalletDialog()),
      ),
      body: wallets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: EmptyState(art: EmptyArt.offline, message: apiErrorText(l10n, e)),
        ),
        data: (all) => RefreshIndicator(
          onRefresh: () => ref.refresh(walletsProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (all.isEmpty) EmptyState(art: EmptyArt.wallet, message: l10n.newWallet),
              for (final w in all)
                Padding(
                  key: ValueKey('wallet-${w.id}'),
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _WalletCard(
                    wallet: w,
                    khmer: khmer,
                    menu: PopupMenuButton<String>(
                      iconColor: Colors.white,
                      onSelected: (action) async {
                        if (action == 'rename') {
                          await showDialog<void>(
                            context: context,
                            builder: (_) => WalletDialog(existing: w),
                          );
                        } else {
                          try {
                            await ref.read(walletsRepositoryProvider).update(w.id, archived: !w.archived);
                            ref.invalidate(walletsProvider);
                          } on ApiException catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(SnackBar(content: Text(apiErrorText(l10n, e))));
                            }
                          }
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(value: 'rename', child: Text(l10n.rename)),
                        PopupMenuItem(value: 'archive', child: Text(w.archived ? l10n.unarchive : l10n.archive)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A wallet as a silk card: indigo for riel, deep jade for dollars, with a faint kbach weave.
class _WalletCard extends StatelessWidget {
  const _WalletCard({required this.wallet, required this.khmer, required this.menu});

  final Wallet wallet;
  final bool khmer;
  final Widget menu;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final w = wallet;
    final riel = w.currency == Currency.khr;
    // Archived wallets are a muted slate, not faded: white text keeps full contrast.
    final colors = w.archived
        ? const [Color(0xFF4A4C5A), Color(0xFF2C2D36)]
        : riel
        ? const [LuyPalette.indigo, Color(0xFF1B1E52)]
        : const [Color(0xFF13654A), Color(0xFF0B3F2E)];
    const onCard = Colors.white;
    final card = Container(
      key: ValueKey('wallet-card-${w.id}'),
      constraints: const BoxConstraints(minHeight: 160),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 8))],
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: KbachPainter(color: Colors.white.withValues(alpha: 0.08), cell: 36),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 8, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    w.archived ? Icons.inventory_2_outlined : Icons.account_balance_wallet_rounded,
                    color: LuyPalette.saffronSoft,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(w.name, style: theme.textTheme.titleMedium?.copyWith(color: onCard)),
                  ),
                  menu,
                ],
              ),
              const SizedBox(height: 18),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  w.balance.format(khmerDigits: khmer),
                  key: ValueKey('balance-${w.id}'),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: onCard,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _Badge(text: '${w.currency.symbol}  ${riel ? l10n.riel : l10n.dollar}'),
                  if (w.archived) _Badge(text: l10n.archived),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return card;
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.white)),
  );
}

/// Create a wallet, or rename [existing]. Currency is fixed after creation.
class WalletDialog extends ConsumerStatefulWidget {
  const WalletDialog({super.key, this.existing});
  final Wallet? existing;

  @override
  ConsumerState<WalletDialog> createState() => _WalletDialogState();
}

class _WalletDialogState extends ConsumerState<WalletDialog> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  final _opening = TextEditingController();
  late Currency _currency = widget.existing?.currency ?? Currency.khr;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final error = validateWallet(l10n, name: _name.text, opening: _opening.text, currency: _currency);
    if (error != null) return setState(() => _error = error);
    final repo = ref.read(walletsRepositoryProvider);
    setState(() => _saving = true);
    try {
      if (widget.existing == null) {
        final opening = _opening.text.trim();
        await repo.create(
          name: _name.text.trim(),
          currency: _currency,
          openingBalanceMinor: opening.isEmpty || opening == '0' ? 0 : Money.parseMinor(opening, _currency)!,
        );
      } else {
        await repo.update(widget.existing!.id, name: _name.text.trim());
      }
      ref.invalidate(walletsProvider);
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
    final creating = widget.existing == null;
    return AlertDialog(
      title: Text(creating ? l10n.newWallet : l10n.rename),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('wallet-name'),
            controller: _name,
            decoration: InputDecoration(labelText: l10n.walletName),
          ),
          if (creating) ...[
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
              key: const ValueKey('wallet-opening'),
              controller: _opening,
              keyboardType: TextInputType.numberWithOptions(decimal: _currency == Currency.usd),
              decoration: InputDecoration(labelText: l10n.openingBalance, suffixText: _currency.symbol),
            ),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(key: const ValueKey('wallet-save'), onPressed: _saving ? null : _save, child: Text(l10n.save)),
      ],
    );
  }
}
