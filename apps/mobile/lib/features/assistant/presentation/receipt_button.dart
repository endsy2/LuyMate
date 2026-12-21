import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../application/assistant_controller.dart';
import '../application/receipt_picker.dart';

/// Camera/gallery receipt → /assistant/receipt → the usual preview card.
class ReceiptButton extends ConsumerWidget {
  const ReceiptButton({super.key});

  Future<void> _go(BuildContext context, WidgetRef ref, {required bool camera}) async {
    final l10n = AppLocalizations.of(context);
    final pick = await ref.read(receiptPickerProvider).pick(camera: camera);
    if (!context.mounted) return;
    switch (pick) {
      case ReceiptImage(:final bytes):
        // Consent to keep the photo is asked every time and defaults to "don't keep" (LM-111).
        final store = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.keepReceiptTitle),
            content: Text(l10n.keepReceiptBody),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.keepReceiptYes)),
              FilledButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.keepReceiptNo)),
            ],
          ),
        );
        if (store == null || !context.mounted) return;
        await ref
            .read(assistantControllerProvider.notifier)
            .sendRequest(
              (repo, locale, _) => repo.receipt(bytes, filename: 'receipt.jpg', locale: locale, store: store),
            );
      case ReceiptPermissionDenied():
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.cameraPermissionTitle),
            content: Text(l10n.cameraPermissionBody),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.close)),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/transactions/new');
                },
                child: Text(l10n.enterManually),
              ),
            ],
          ),
        );
      case ReceiptTooLarge():
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.receiptTooLarge)));
      case ReceiptCancelled():
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final busy = ref.watch(assistantControllerProvider.select((s) => s.sending));
    return PopupMenuButton<bool>(
      key: const ValueKey('receipt-button'),
      tooltip: l10n.scanReceipt,
      enabled: !busy,
      icon: const Icon(Icons.receipt_long_outlined),
      onSelected: (camera) => _go(context, ref, camera: camera),
      itemBuilder: (_) => [
        PopupMenuItem(value: true, child: Text(l10n.takePhoto)),
        PopupMenuItem(value: false, child: Text(l10n.chooseFromGallery)),
      ],
    );
  }
}
