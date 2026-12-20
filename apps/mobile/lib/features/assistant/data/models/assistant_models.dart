import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/money/money.dart';

part 'assistant_models.freezed.dart';
part 'assistant_models.g.dart';

enum AssistantStatus { preview, clarification, answer, unsupported }

enum TransactionType { expense, income }

@freezed
abstract class AssistantMessage with _$AssistantMessage {
  const factory AssistantMessage({required String text, required String locale}) = _AssistantMessage;
  factory AssistantMessage.fromJson(Map<String, Object?> json) => _$AssistantMessageFromJson(json);
}

@freezed
abstract class AudioPayload with _$AudioPayload {
  const factory AudioPayload({required String mimeType, required String base64, int? durationMs}) = _AudioPayload;
  factory AudioPayload.fromJson(Map<String, Object?> json) => _$AudioPayloadFromJson(json);
}

/// One prepared transaction. Amounts are integer minor units (USD cents, whole riel).
@freezed
abstract class DraftTransaction with _$DraftTransaction {
  const DraftTransaction._();
  const factory DraftTransaction({
    required TransactionType type,
    required int amountMinor,
    required String currency,
    required String categoryKey,
    required String walletId,
    required String localDate,
    String? note,
    String? amountSource,
  }) = _DraftTransaction;
  factory DraftTransaction.fromJson(Map<String, Object?> json) => _$DraftTransactionFromJson(json);

  Money get money => Money(amountMinor, Currency.fromCode(currency));
}

/// A same-currency move between two of the user's wallets (LM-033).
@freezed
abstract class DraftTransfer with _$DraftTransfer {
  const DraftTransfer._();
  const factory DraftTransfer({
    required String fromWalletId,
    required String toWalletId,
    String? fromWalletName,
    String? toWalletName,
    required int amountMinor,
    required String currency,
    required String localDate,
    String? note,
  }) = _DraftTransfer;
  factory DraftTransfer.fromJson(Map<String, Object?> json) => _$DraftTransferFromJson(json);

  Money get money => Money(amountMinor, Currency.fromCode(currency));
}

/// The existing transaction an update/delete draft acts on (LM-054).
@freezed
abstract class DraftTarget with _$DraftTarget {
  const DraftTarget._();
  const factory DraftTarget({
    required String id,
    required TransactionType type,
    required int amountMinor,
    required String currency,
    required String categoryKey,
    required String walletId,
    required String localDate,
    String? note,
  }) = _DraftTarget;
  factory DraftTarget.fromJson(Map<String, Object?> json) => _$DraftTargetFromJson(json);

  DraftTransaction get asItem => DraftTransaction(
    type: type,
    amountMinor: amountMinor,
    currency: currency,
    categoryKey: categoryKey,
    walletId: walletId,
    localDate: localDate,
    note: note,
  );
}

enum DraftKind { transactions, transfer, update, delete }

@freezed
abstract class Draft with _$Draft {
  const factory Draft({
    required String id,
    required int expiresAt,
    @Default(DraftKind.transactions) DraftKind kind,
    @Default(<DraftTransaction>[]) List<DraftTransaction> transactions,
    DraftTransfer? transfer,
    DraftTarget? target,
  }) = _Draft;
  factory Draft.fromJson(Map<String, Object?> json) => _$DraftFromJson(json);
}

@freezed
abstract class Clarification with _$Clarification {
  const factory Clarification({required List<String> reasons}) = _Clarification;
  factory Clarification.fromJson(Map<String, Object?> json) => _$ClarificationFromJson(json);
}

@freezed
abstract class AssistantResponse with _$AssistantResponse {
  const factory AssistantResponse({
    required String requestId,
    required String intent,
    required AssistantStatus status,
    required AssistantMessage message,
    String? transcript,
    Draft? draft,
    Clarification? clarification,
    Map<String, Object?>? data,
    AudioPayload? audio,
    String? audioError,
    String? receiptId,
  }) = _AssistantResponse;
  factory AssistantResponse.fromJson(Map<String, Object?> json) => _$AssistantResponseFromJson(json);
}

@freezed
abstract class ConfirmResult with _$ConfirmResult {
  const factory ConfirmResult({
    required String draftId,
    required bool replayed,
    required List<String> transactionIds,
    required AssistantMessage message,
    AudioPayload? audio,
    String? audioError,
  }) = _ConfirmResult;
  factory ConfirmResult.fromJson(Map<String, Object?> json) => _$ConfirmResultFromJson(json);
}
