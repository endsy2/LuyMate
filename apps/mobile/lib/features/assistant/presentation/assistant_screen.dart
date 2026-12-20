import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/categories/category_names.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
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
        title: Text(l10n.assistantTitle),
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
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(l10n.assistantHint, textAlign: TextAlign.center),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: state.entries.length,
                    itemBuilder: (context, i) => _EntryView(index: i, entry: state.entries[i]),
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
                      key: const ValueKey('assistant-input'),
                      controller: _input,
                      enabled: !state.sending,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: l10n.assistantInputHint,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const ReceiptButton(),
                  const VoiceInputButton(),
                  IconButton(
                    key: const ValueKey('assistant-send'),
                    tooltip: l10n.send,
                    icon: const Icon(Icons.send),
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
      return _Bubble(alignEnd: true, color: theme.colorScheme.primaryContainer, child: Text(entry.text!));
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
        color: theme.colorScheme.secondaryContainer,
        child: Row(
          children: [
            const Icon(Icons.check_circle_outline),
            const SizedBox(width: 8),
            Expanded(child: Text(entry.text!)),
            if (entry.audio != null) AudioReplyButton(audio: entry.audio!, autoplay: true),
          ],
        ),
      );
    }
    final res = entry.response!;
    return _Bubble(
      color: theme.colorScheme.surfaceContainerHigh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (res.draft == null)
            Row(
              children: [
                Expanded(child: Text(res.message.text)),
                if (res.audio != null) AudioReplyButton(audio: res.audio!, autoplay: true),
              ],
            )
          else
            _PreviewCard(index: index, entry: entry),
          if (res.audioError != null && res.audio == null && ref.watch(voiceReplyProvider))
            Text(l10n.audioUnavailable, style: theme.textTheme.bodySmall),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.reviewAndConfirm, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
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
            subtitle: Text(khmer ? toKhmerDigits(draft.target!.localDate) : draft.target!.localDate),
          ),
        // One line per item; each keeps its own currency.
        if (draft.kind == DraftKind.transactions)
          for (final (i, t) in draft.transactions.indexed)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(previewLine(t, l10n, khmer: khmer), key: ValueKey('preview-$index-$i')),
              subtitle: Text(khmer ? toKhmerDigits(t.localDate) : t.localDate),
              trailing: status == DraftStatus.pending
                  ? IconButton(
                      tooltip: l10n.edit,
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _edit(context, ref, draft, i),
                    )
                  : null,
            ),
        const SizedBox(height: 8),
        switch (status) {
          _ when !_hasDetails(draft) => Text(l10n.errorGeneric),
          DraftStatus.pending || DraftStatus.confirming || DraftStatus.editing => FilledButton.icon(
            key: ValueKey('confirm-$index'),
            icon: status != DraftStatus.pending
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.check),
            label: Text(l10n.confirm),
            onPressed: status == DraftStatus.pending ? () => controller.confirm(index) : null,
          ),
          DraftStatus.confirmed => Text(l10n.saved, key: ValueKey('saved-$index')),
          DraftStatus.expired => Text(l10n.errorDraftExpired, key: ValueKey('expired-$index')),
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
  Widget build(BuildContext context) => Align(
    alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.85),
      child: Card(
        color: color,
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: Padding(padding: const EdgeInsets.all(12), child: child),
      ),
    ),
  );
}
