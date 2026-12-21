import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/ornament_app_bar.dart';

import '../../../core/categories/category_names.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/ui/category_avatar.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/auth_service.dart';
import '../../categories/data/categories_repository.dart';
import '../../categories/presentation/category_picker.dart';
import '../../../app/refresh.dart';
import '../../offline/offline_cache.dart';
import '../../wallets/data/wallets_repository.dart';
import '../data/transactions_repository.dart';

/// Today in Asia/Phnom_Penh (UTC+7, no DST) as YYYY-MM-DD.
String phnomPenhToday([DateTime? now]) =>
    (now ?? DateTime.now()).toUtc().add(const Duration(hours: 7)).toIso8601String().substring(0, 10);

/// Manual entry (LM-031) and edit (LM-032). Works without the AI assistant.
class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({super.key, this.existing});
  final Txn? existing;

  @override
  ConsumerState<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  /// One id per form: a retried save after a network error cannot create a duplicate.
  final _clientId = uuidV4();
  late final _amount = TextEditingController(
    text: widget.existing == null ? '' : widget.existing!.money.format().replaceAll(RegExp(r'[^\d.]'), ''),
  );
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late String _type = widget.existing?.type ?? 'expense';
  late String? _walletId = widget.existing?.walletId;
  late String? _categoryKey = widget.existing?.categoryKey;
  late String _date = widget.existing?.localDate ?? phnomPenhToday();
  String? _amountError;
  String? _formError;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateTime.parse(phnomPenhToday());
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(_date),
      firstDate: DateTime(2000),
      lastDate: today, // no future dates
    );
    if (picked != null) setState(() => _date = picked.toIso8601String().substring(0, 10));
  }

  Future<void> _save(List<Wallet> wallets) async {
    final l10n = AppLocalizations.of(context);
    final wallet = wallets.where((w) => w.id == _walletId).firstOrNull;
    if (wallet == null || _categoryKey == null) return setState(() => _formError = l10n.errorValidation);
    final minor = Money.parseMinor(_amount.text, wallet.currency);
    if (minor == null) {
      return setState(
        () => _amountError = wallet.currency == Currency.khr ? l10n.invalidAmountKhr : l10n.invalidAmount,
      );
    }
    final note = _note.text.trim();
    final input = TxnInput(
      walletId: wallet.id,
      type: _type,
      money: Money(minor, wallet.currency),
      categoryKey: _categoryKey!,
      localDate: _date,
      note: note.isEmpty ? null : note,
    );
    setState(() {
      _saving = true;
      _amountError = null;
      _formError = null;
    });
    final repo = ref.read(transactionsRepositoryProvider);
    try {
      widget.existing == null
          ? await repo.create(input, clientId: _clientId)
          : await repo.update(widget.existing!.id, input);
      invalidateMoneyViews(ref.invalidate);
      if (mounted) Navigator.of(context).pop(true);
    } on NetworkException {
      if (!mounted) return;
      if (widget.existing != null) {
        setState(() => _formError = l10n.errorNetwork);
        return;
      }
      // Offline: keep it in the outbox; it is sent later with the same clientId, so it can never duplicate.
      await ref.read(outboxServiceProvider).enqueue(input, clientId: _clientId);
      ref.invalidate(outboxEntriesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.savedOffline)));
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _formError = apiErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final wallets = ref.watch(walletsProvider);
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final categoryLabel = _categoryKey == null
        ? l10n.chooseCategory
        : categories.where((c) => c.key == _categoryKey).firstOrNull?.name(khmer: khmer) ??
              categoryName(_categoryKey!, khmer: khmer);
    return Scaffold(
      appBar: OrnamentAppBar(title: Text(widget.existing == null ? l10n.addTransaction : l10n.editTransaction)),
      body: wallets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(apiErrorText(l10n, e))),
        data: (all) {
          final active = all.where((w) => !w.archived || w.id == _walletId).toList();
          _walletId ??= active.firstOrNull?.id;
          final wallet = active.where((w) => w.id == _walletId).firstOrNull;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'expense', label: Text(l10n.kindExpense)),
                  ButtonSegment(value: 'income', label: Text(l10n.kindIncome)),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() {
                  _type = s.first;
                  _categoryKey = null; // category kind must match the type
                }),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: const ValueKey('form-wallet'),
                initialValue: _walletId,
                decoration: InputDecoration(labelText: l10n.wallet),
                items: [
                  for (final w in active)
                    DropdownMenuItem(value: w.id, child: Text('${w.name} (${w.currency.symbol})')),
                ],
                onChanged: (v) => setState(() {
                  final before = active.where((w) => w.id == _walletId).firstOrNull?.currency;
                  final after = active.where((w) => w.id == v).firstOrNull?.currency;
                  // A number typed for one currency means something else in another: make the user re-enter it.
                  if (before != after) _amount.clear();
                  _walletId = v;
                }),
              ),
              const SizedBox(height: 12),
              // The amount is the hero of this form: big digits, currency from the chosen wallet.
              TextField(
                key: const ValueKey('form-amount'),
                controller: _amount,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                // Riel has no decimals: the keypad offers a decimal point only for USD.
                keyboardType: TextInputType.numberWithOptions(decimal: wallet?.currency == Currency.usd),
                decoration: InputDecoration(
                  labelText: l10n.amount,
                  suffixText: wallet?.currency.symbol,
                  errorText: _amountError,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                key: const ValueKey('form-category'),
                contentPadding: EdgeInsets.zero,
                leading: CategoryAvatar(categoryKey: _categoryKey),
                title: Text(l10n.category),
                subtitle: Text(categoryLabel),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final c = await showCategoryPicker(context, kind: _type);
                  if (c != null) setState(() => _categoryKey = c.key);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.date),
                subtitle: Text(khmer ? toKhmerDigits(_date) : _date),
                leading: const Icon(Icons.calendar_month_rounded),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickDate,
              ),
              TextField(
                controller: _note,
                maxLength: 200,
                decoration: InputDecoration(labelText: l10n.note),
              ),
              if (_formError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_formError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const ValueKey('form-save'),
                onPressed: _saving ? null : () => _save(all),
                icon: const Icon(Icons.check_rounded),
                label: Text(l10n.save),
              ),
            ],
          );
        },
      ),
    );
  }
}
