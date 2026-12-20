import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Server limit for receipt images (AI_MAX_IMAGE_BYTES default).
const maxReceiptBytes = 5000000;

sealed class ReceiptPick {
  const ReceiptPick();
}

final class ReceiptImage extends ReceiptPick {
  const ReceiptImage(this.bytes);
  final Uint8List bytes;
}

final class ReceiptCancelled extends ReceiptPick {
  const ReceiptCancelled();
}

final class ReceiptPermissionDenied extends ReceiptPick {
  const ReceiptPermissionDenied();
}

final class ReceiptTooLarge extends ReceiptPick {
  const ReceiptTooLarge();
}

/// Takes or chooses a receipt photo, re-encoded as JPEG (max 2048 px, quality 80) so it stays well under 5 MB.
class ReceiptPicker {
  ReceiptPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  Future<ReceiptPick> pick({required bool camera}) async {
    try {
      final file = await _picker.pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 80,
        requestFullMetadata: false,
      );
      if (file == null) return const ReceiptCancelled();
      final bytes = await file.readAsBytes();
      return bytes.length > maxReceiptBytes ? const ReceiptTooLarge() : ReceiptImage(bytes);
    } on PlatformException catch (e) {
      if (e.code.contains('access_denied')) return const ReceiptPermissionDenied();
      rethrow;
    }
  }
}

final receiptPickerProvider = Provider<ReceiptPicker>((ref) => ReceiptPicker());
