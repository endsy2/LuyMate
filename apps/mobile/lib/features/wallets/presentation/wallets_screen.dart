import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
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
      appBar: AppBar(title: Text(l10n.wallets)),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(l10n.newWallet),
        onPressed: () => showDialog<void>(context: context, builder: (_) => const WalletDialog()),
      ),
      body: wallets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(apiErrorText(l10n, e))),
        data: (all) => RefreshIndicator(
          onRefresh: () => ref.refresh(walletsProvider.future),
          child: ListView(
            children: [
              for (final w in all)
                ListTile(
                  key: ValueKey('wallet-${w.id}'),
                  leading: Icon(w.archived ? Icons.inventory_2_outlined : Icons.account_balance_wallet_outlined),
                  title: Text(w.name),
                  subtitle: w.archived ? Text(l10n.archived) : null,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        w.balance.format(khmerDigits: khmer),
                        key: ValueKey('balance-${w.id}'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      PopupMenuButton<String>(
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
