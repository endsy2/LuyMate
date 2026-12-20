// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'assistant_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AssistantMessage _$AssistantMessageFromJson(Map<String, dynamic> json) =>
    _AssistantMessage(text: json['text'] as String, locale: json['locale'] as String);

Map<String, dynamic> _$AssistantMessageToJson(_AssistantMessage instance) => <String, dynamic>{
  'text': instance.text,
  'locale': instance.locale,
};

_AudioPayload _$AudioPayloadFromJson(Map<String, dynamic> json) => _AudioPayload(
  mimeType: json['mimeType'] as String,
  base64: json['base64'] as String,
  durationMs: (json['durationMs'] as num?)?.toInt(),
);

Map<String, dynamic> _$AudioPayloadToJson(_AudioPayload instance) => <String, dynamic>{
  'mimeType': instance.mimeType,
  'base64': instance.base64,
  'durationMs': instance.durationMs,
};

_DraftTransaction _$DraftTransactionFromJson(Map<String, dynamic> json) => _DraftTransaction(
  type: $enumDecode(_$TransactionTypeEnumMap, json['type']),
  amountMinor: (json['amountMinor'] as num).toInt(),
  currency: json['currency'] as String,
  categoryKey: json['categoryKey'] as String,
  walletId: json['walletId'] as String,
  localDate: json['localDate'] as String,
  note: json['note'] as String?,
  amountSource: json['amountSource'] as String?,
);

Map<String, dynamic> _$DraftTransactionToJson(_DraftTransaction instance) => <String, dynamic>{
  'type': _$TransactionTypeEnumMap[instance.type]!,
  'amountMinor': instance.amountMinor,
  'currency': instance.currency,
  'categoryKey': instance.categoryKey,
  'walletId': instance.walletId,
  'localDate': instance.localDate,
  'note': instance.note,
  'amountSource': instance.amountSource,
};

const _$TransactionTypeEnumMap = {TransactionType.expense: 'expense', TransactionType.income: 'income'};

_DraftTransfer _$DraftTransferFromJson(Map<String, dynamic> json) => _DraftTransfer(
  fromWalletId: json['fromWalletId'] as String,
  toWalletId: json['toWalletId'] as String,
  fromWalletName: json['fromWalletName'] as String?,
  toWalletName: json['toWalletName'] as String?,
  amountMinor: (json['amountMinor'] as num).toInt(),
  currency: json['currency'] as String,
  localDate: json['localDate'] as String,
  note: json['note'] as String?,
);

Map<String, dynamic> _$DraftTransferToJson(_DraftTransfer instance) => <String, dynamic>{
  'fromWalletId': instance.fromWalletId,
  'toWalletId': instance.toWalletId,
  'fromWalletName': instance.fromWalletName,
  'toWalletName': instance.toWalletName,
  'amountMinor': instance.amountMinor,
  'currency': instance.currency,
  'localDate': instance.localDate,
  'note': instance.note,
};

_DraftTarget _$DraftTargetFromJson(Map<String, dynamic> json) => _DraftTarget(
  id: json['id'] as String,
  type: $enumDecode(_$TransactionTypeEnumMap, json['type']),
  amountMinor: (json['amountMinor'] as num).toInt(),
  currency: json['currency'] as String,
  categoryKey: json['categoryKey'] as String,
  walletId: json['walletId'] as String,
  localDate: json['localDate'] as String,
  note: json['note'] as String?,
);

Map<String, dynamic> _$DraftTargetToJson(_DraftTarget instance) => <String, dynamic>{
  'id': instance.id,
  'type': _$TransactionTypeEnumMap[instance.type]!,
  'amountMinor': instance.amountMinor,
  'currency': instance.currency,
  'categoryKey': instance.categoryKey,
  'walletId': instance.walletId,
  'localDate': instance.localDate,
  'note': instance.note,
};

_Draft _$DraftFromJson(Map<String, dynamic> json) => _Draft(
  id: json['id'] as String,
  expiresAt: (json['expiresAt'] as num).toInt(),
  kind: $enumDecodeNullable(_$DraftKindEnumMap, json['kind']) ?? DraftKind.transactions,
  transactions:
      (json['transactions'] as List<dynamic>?)
          ?.map((e) => DraftTransaction.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <DraftTransaction>[],
  transfer: json['transfer'] == null ? null : DraftTransfer.fromJson(json['transfer'] as Map<String, dynamic>),
  target: json['target'] == null ? null : DraftTarget.fromJson(json['target'] as Map<String, dynamic>),
);

Map<String, dynamic> _$DraftToJson(_Draft instance) => <String, dynamic>{
  'id': instance.id,
  'expiresAt': instance.expiresAt,
  'kind': _$DraftKindEnumMap[instance.kind]!,
  'transactions': instance.transactions.map((e) => e.toJson()).toList(),
  'transfer': instance.transfer?.toJson(),
  'target': instance.target?.toJson(),
};

const _$DraftKindEnumMap = {
  DraftKind.transactions: 'transactions',
  DraftKind.transfer: 'transfer',
  DraftKind.update: 'update',
  DraftKind.delete: 'delete',
};

_Clarification _$ClarificationFromJson(Map<String, dynamic> json) =>
    _Clarification(reasons: (json['reasons'] as List<dynamic>).map((e) => e as String).toList());

Map<String, dynamic> _$ClarificationToJson(_Clarification instance) => <String, dynamic>{'reasons': instance.reasons};

_AssistantResponse _$AssistantResponseFromJson(Map<String, dynamic> json) => _AssistantResponse(
  requestId: json['requestId'] as String,
  intent: json['intent'] as String,
  status: $enumDecode(_$AssistantStatusEnumMap, json['status']),
  message: AssistantMessage.fromJson(json['message'] as Map<String, dynamic>),
  transcript: json['transcript'] as String?,
  draft: json['draft'] == null ? null : Draft.fromJson(json['draft'] as Map<String, dynamic>),
  clarification: json['clarification'] == null
      ? null
      : Clarification.fromJson(json['clarification'] as Map<String, dynamic>),
  data: json['data'] as Map<String, dynamic>?,
  audio: json['audio'] == null ? null : AudioPayload.fromJson(json['audio'] as Map<String, dynamic>),
  audioError: json['audioError'] as String?,
  receiptId: json['receiptId'] as String?,
);

Map<String, dynamic> _$AssistantResponseToJson(_AssistantResponse instance) => <String, dynamic>{
  'requestId': instance.requestId,
  'intent': instance.intent,
  'status': _$AssistantStatusEnumMap[instance.status]!,
  'message': instance.message.toJson(),
  'transcript': instance.transcript,
  'draft': instance.draft?.toJson(),
  'clarification': instance.clarification?.toJson(),
  'data': instance.data,
  'audio': instance.audio?.toJson(),
  'audioError': instance.audioError,
  'receiptId': instance.receiptId,
};

const _$AssistantStatusEnumMap = {
  AssistantStatus.preview: 'preview',
  AssistantStatus.clarification: 'clarification',
  AssistantStatus.answer: 'answer',
  AssistantStatus.unsupported: 'unsupported',
};

_ConfirmResult _$ConfirmResultFromJson(Map<String, dynamic> json) => _ConfirmResult(
  draftId: json['draftId'] as String,
  replayed: json['replayed'] as bool,
  transactionIds: (json['transactionIds'] as List<dynamic>).map((e) => e as String).toList(),
  message: AssistantMessage.fromJson(json['message'] as Map<String, dynamic>),
  audio: json['audio'] == null ? null : AudioPayload.fromJson(json['audio'] as Map<String, dynamic>),
  audioError: json['audioError'] as String?,
);

Map<String, dynamic> _$ConfirmResultToJson(_ConfirmResult instance) => <String, dynamic>{
  'draftId': instance.draftId,
  'replayed': instance.replayed,
  'transactionIds': instance.transactionIds,
  'message': instance.message.toJson(),
  'audio': instance.audio?.toJson(),
  'audioError': instance.audioError,
};
