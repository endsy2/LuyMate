import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../wallets/data/wallets_repository.dart';
import '../../transactions/presentation/transaction_form_screen.dart' show phnomPenhToday;
import '../../../core/dates/friendly_date.dart';

import '../../../core/categories/category_names.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/palette.dart';
import '../../../core/ui/category_avatar.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/lotus.dart';
import '../../../core/ui/receipt_card.dart';
import '../../../l10n/app_localizations.dart';
import '../application/assistant_controller.dart';
import '../data/models/assistant_models.dart';
import 'audio_reply_button.dart';
import 'receipt_button.dart';
import 'voice_input_button.dart';

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    ref.read(assistantControllerProvider.notifier).send(text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(assistantControllerProvider);
    final voiceReply = ref.watch(voiceReplyProvider);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const _LuyAvatar(),
            const SizedBox(width: 10),
            Flexible(child: Text(l10n.assistantTitle)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: voiceReply ? l10n.muteReplies : l10n.unmuteReplies,
            icon: Icon(voiceReply ? Icons.volume_up_outlined : Icons.volume_off_outlined),
            onPressed: () => ref.read(voiceReplyProvider.notifier).set(!voiceReply),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: state.entries.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      child: EmptyState(art: EmptyArt.lotus, message: l10n.assistantHint),
                    ),
                  )
                // Reversed so the list is anchored at the newest message and follows the conversation.
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(12),
                    itemCount: state.entries.length,
                    itemBuilder: (context, i) {
                      final index = state.entries.length - 1 - i;
                      return _EntryView(index: index, entry: state.entries[index]);
                    },
                  ),
          ),
          if (state.sending) const LinearProgressIndicator(),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      // Pill-shaped composer; the theme supplies the filled look.
                      key: const ValueKey('assistant-input'),
                      controller: _input,
                      enabled: !state.sending,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: l10n.assistantInputHint,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      ),
                    ),
                  ),
                  const ReceiptButton(),
                  const VoiceInputButton(),
                  IconButton.filled(
                    key: const ValueKey('assistant-send'),
                    tooltip: l10n.send,
                    icon: const Icon(Icons.send_rounded),
                    onPressed: state.sending ? null : _send,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryView extends ConsumerWidget {
  const _EntryView({required this.index, required this.entry});
  final int index;
  final ChatEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (entry.fromUser) {
      return _Bubble(
        alignEnd: true,
        color: theme.colorScheme.primary,
        child: Text(entry.text!, style: TextStyle(color: theme.colorScheme.onPrimary)),
      );
    }
    if (entry.error != null) {
      return _Bubble(
        color: theme.colorScheme.errorContainer,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(apiErrorText(l10n, entry.error!)),
            if (entry.offersManualEntry)
              TextButton.icon(
                icon: const Icon(Icons.edit_note),
                label: Text(l10n.enterManually),
                onPressed: () => context.push('/transactions/new'),
              ),
          ],
        ),
      );
    }
    if (entry.response == null) {
      // Confirmation after saving.
      return _Bubble(
        color: context.luy.ok.withValues(alpha: 0.14),
        child: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: context.luy.ok),
            const SizedBox(width: 8),
            Expanded(child: Text(entry.text!)),
            if (entry.audio != null) AudioReplyButton(audio: entry.audio!, autoplay: true),
          ],
        ),
      );
    }
    final res = entry.response!;
    final audioNote = res.audioError != null && res.audio == null && ref.watch(voiceReplyProvider)
        ? Text(l10n.audioUnavailable, style: theme.textTheme.bodySmall)
        : null;
    if (res.draft != null) {
      // A draft is shown as a paper receipt the user signs off with "confirm".
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReceiptCard(
              child: _PreviewCard(index: index, entry: entry),
            ),
            ?audioNote,
          ],
        ),
      );
    }
    return _Bubble(
      color: theme.colorScheme.surfaceContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(res.message.text)),
              if (res.audio != null) AudioReplyButton(audio: res.audio!, autoplay: true),
            ],
          ),
          ?audioNote,
        ],
      ),
    );
  }
}

class _PreviewCard extends ConsumerWidget {
  const _PreviewCard({required this.index, required this.entry});
  final int index;
  final ChatEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final draft = entry.response!.draft!;
    final status = entry.draftStatus!;
    final controller = ref.read(assistantControllerProvider.notifier);
    final today = phnomPenhToday();
    final wallets = ref.watch(walletsProvider).value ?? const <Wallet>[];
    // "ថ្ងៃនេះ · សាច់ប្រាក់ រៀល": when, and which wallet the money comes from.
    String detail(String localDate, String walletId) {
      final when = friendlyDate(localDate, today: today, khmer: khmer);
      final wallet = wallets.where((w) => w.id == walletId).firstOrNull?.name;
      return wallet == null ? when : '$when · $wallet';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.receipt_long_rounded, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.reviewAndConfirm, style: Theme.of(context).textTheme.titleMedium)),
          ],
        ),
        const DashedDivider(),
        if (draft.kind == DraftKind.transfer && draft.transfer != null)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.swap_horiz),
            title: Text(transferLine(draft.transfer!, l10n, khmer: khmer), key: ValueKey('preview-$index-transfer')),
          ),
        if ((draft.kind == DraftKind.update || draft.kind == DraftKind.delete) && draft.target != null)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(draft.kind == DraftKind.delete ? Icons.delete_outline : Icons.edit_outlined),
            title: Text(
              draft.kind == DraftKind.delete
                  ? l10n.willDelete(previewLine(draft.target!.asItem, l10n, khmer: khmer))
                  : l10n.willChange(
                      previewLine(draft.target!.asItem, l10n, khmer: khmer),
                      draft.transactions.isEmpty ? '' : previewLine(draft.transactions.first, l10n, khmer: khmer),
                    ),
              key: ValueKey('preview-$index-${draft.kind.name}'),
            ),
            subtitle: Text(detail(draft.target!.localDate, draft.target!.walletId)),
          ),
        // One line per item; each keeps its own currency.
        if (draft.kind == DraftKind.transactions)
          for (final (i, t) in draft.transactions.indexed)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: CategoryAvatar(categoryKey: t.categoryKey, size: 36),
              title: Text(previewLine(t, l10n, khmer: khmer), key: ValueKey('preview-$index-$i')),
              subtitle: Text(detail(t.localDate, t.walletId), key: ValueKey('preview-$index-$i-detail')),
              trailing: status == DraftStatus.pending
                  ? IconButton(
                      tooltip: l10n.edit,
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _edit(context, ref, draft, i),
                    )
                  : null,
            ),
        const DashedDivider(),
        const SizedBox(height: 4),
        switch (status) {
          _ when !_hasDetails(draft) => Text(l10n.errorGeneric),
          DraftStatus.pending || DraftStatus.confirming || DraftStatus.editing => Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: ValueKey('discard-$index'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  onPressed: status == DraftStatus.pending ? () => controller.discard(index) : null,
                  child: Text(l10n.discard),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  key: ValueKey('confirm-$index'),
                  icon: status != DraftStatus.pending
                      ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.check),
                  label: Text(l10n.confirm),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  onPressed: status == DraftStatus.pending ? () => controller.confirm(index) : null,
                ),
              ),
            ],
          ),
          DraftStatus.confirmed => Center(
            child: StampMark(key: ValueKey('saved-$index'), label: l10n.saved),
          ),
          DraftStatus.expired => Text(l10n.errorDraftExpired, key: ValueKey('expired-$index')),
          DraftStatus.discarded => Text(l10n.draftDiscarded, key: ValueKey('discarded-$index')),
        },
      ],
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Draft draft, int i) async {
    final edited = await showModalBottomSheet<DraftTransaction>(
      context: context,
      isScrollControlled: true,
      builder: (_) => EditDraftItemSheet(item: draft.transactions[i]),
    );
    if (edited == null) return;
    final items = [...draft.transactions]..[i] = edited;
    try {
      await ref.read(assistantControllerProvider.notifier).editDraft(index, items);
    } on ApiException {
      // Shown as an error entry by the controller.
    }
  }
}

/// A transfer/update/delete draft must say what it will do before it can be confirmed.
bool _hasDetails(Draft d) => switch (d.kind) {
  DraftKind.transactions => d.transactions.isNotEmpty,
  DraftKind.transfer => d.transfer != null,
  DraftKind.update || DraftKind.delete => d.target != null,
};

/// "ផ្ទេរ $50.00 ពី ABA ទៅ សាច់ប្រាក់" — one currency, no conversion.
String transferLine(DraftTransfer t, AppLocalizations l10n, {required bool khmer}) =>
    l10n.transferPreview(t.money.format(khmerDigits: khmer), t.fromWalletName ?? '', t.toWalletName ?? '');

/// "ចំណាយ ១២,០០០ ៛ (អាហារ)" / "Expense 12,000 ៛ (Food)".
String previewLine(DraftTransaction t, AppLocalizations l10n, {required bool khmer}) {
  final kind = t.type == TransactionType.expense ? l10n.kindExpense : l10n.kindIncome;
  return '$kind ${t.money.format(khmerDigits: khmer)} (${categoryName(t.categoryKey, khmer: khmer)})';
}

/// LM-051: edit amount, category and note of one draft item. Currency and wallet stay as prepared.
class EditDraftItemSheet extends StatefulWidget {
  const EditDraftItemSheet({super.key, required this.item});
  final DraftTransaction item;

  @override
  State<EditDraftItemSheet> createState() => _EditDraftItemSheetState();
}

class _EditDraftItemSheetState extends State<EditDraftItemSheet> {
  late final _amount = TextEditingController(text: widget.item.money.format().replaceAll(RegExp(r'[^\d.]'), ''));
  late final _note = TextEditingController(text: widget.item.note ?? '');
  late String _category = widget.item.categoryKey;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = AppLocalizations.of(context);
    final currency = Currency.fromCode(widget.item.currency);
    final minor = Money.parseMinor(_amount.text, currency);
    if (minor == null) return setState(() => _error = l10n.invalidAmount);
    final note = _note.text.trim();
    Navigator.of(
      context,
    ).pop(widget.item.copyWith(amountMinor: minor, categoryKey: _category, note: note.isEmpty ? null : note));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final kind = widget.item.type.name;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.edit, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('edit-amount'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.amount,
              suffixText: Currency.fromCode(widget.item.currency).symbol,
              errorText: _error,
            ),
          ),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: InputDecoration(labelText: l10n.category),
            items: [
              for (final e in systemCategoryNames.entries.where((e) => e.value.kind == kind))
                DropdownMenuItem(value: e.key, child: Text(khmer ? e.value.km : e.value.en)),
            ],
            onChanged: (v) => setState(() => _category = v ?? _category),
          ),
          TextField(
            controller: _note,
            maxLength: 80,
            decoration: InputDecoration(labelText: l10n.note),
          ),
          FilledButton(key: const ValueKey('edit-save'), onPressed: _save, child: Text(l10n.save)),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.child, required this.color, this.alignEnd = false});
  final Widget child;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(22);
    const tail = Radius.circular(6);
    final bubble = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.only(
            topLeft: r,
            topRight: r,
            bottomLeft: alignEnd ? r : tail,
            bottomRight: alignEnd ? tail : r,
          ),
        ),
        child: child,
      ),
    );
    return Row(
      mainAxisAlignment: alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!alignEnd) ...[const _LuyAvatar(size: 28), const SizedBox(width: 6)],
        Flexible(child: bubble),
      ],
    );
  }
}

/// LuyMate's little lotus face, next to its messages.
class _LuyAvatar extends StatelessWidget {
  const _LuyAvatar({this.size = 36});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.3),
      ),
      child: Lotus(progress: 1, size: size * 0.84),
    ),
  );
}
