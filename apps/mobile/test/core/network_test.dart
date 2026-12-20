import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/network/api_exception.dart';
import 'package:luymate/features/assistant/data/models/assistant_models.dart';
import 'package:luymate/l10n/app_localizations_en.dart';
import 'package:luymate/l10n/app_localizations_km.dart';

/// The documented AssistantResponse example from docs/api/API_CONTRACTS.md.
const documentedExample = {
  'requestId': 'req_1',
  'intent': 'CREATE_EXPENSE',
  'status': 'preview',
  'message': {'text': 'សូមពិនិត្យ និងបញ្ជាក់៖\n• ចំណាយ ១២,០០០ ៛ (អាហារ) ថ្ងៃនេះ', 'locale': 'km'},
  'transcript': 'ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ',
  'draft': {
    'id': 'drf_1',
    'expiresAt': 1797566400000,
    'transactions': [
      {
        'type': 'expense',
        'amountMinor': 12000,
        'currency': 'KHR',
        'categoryKey': 'food',
        'walletId': 'wal_1',
        'localDate': '2026-12-18',
        'note': null,
        'amountSource': 'text',
      },
    ],
  },
  'clarification': {
    'reasons': ['MISSING_CURRENCY'],
  },
  'data': {
    'period': 'this_month',
    'totals': {'USD': 200, 'KHR': 8000},
  },
  'audio': {'mimeType': 'audio/wav', 'base64': 'UklGR', 'durationMs': 1800},
  'audioError': null,
};

DioException httpError(int status, Object? body) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status, data: body),
  );
}

Map<String, Object> err(String code) => {
  'error': {'code': code, 'message': 'english text'},
};

void main() {
  test('AssistantResponse.fromJson parses the documented example; money stays int minor units', () {
    final r = AssistantResponse.fromJson(documentedExample);
    expect(r.status, AssistantStatus.preview);
    expect(r.message.locale, 'km');
    final tx = r.draft!.transactions.single;
    expect(tx.type, TransactionType.expense);
    expect(tx.amountMinor, 12000);
    expect(tx.money, const Money(12000, Currency.khr));
    expect(tx.note, isNull);
    expect(r.clarification!.reasons, ['MISSING_CURRENCY']);
    expect(r.audio!.durationMs, 1800);
    expect(r.audioError, isNull);
    expect(AssistantResponse.fromJson(r.toJson()), r);
  });

  test('ConfirmResult.fromJson parses a confirm without audio', () {
    final c = ConfirmResult.fromJson({
      'draftId': 'drf_1',
      'replayed': true,
      'transactionIds': ['drf_1_0'],
      'message': {'text': 'Saved 1 transaction.', 'locale': 'en'},
      'audio': null,
      'audioError': null,
    });
    expect(c.replayed, isTrue);
    expect(c.audio, isNull);
  });

  test('server error codes map to typed exceptions', () {
    expect(ApiException.fromDio(httpError(503, err('AI_UNAVAILABLE'))), isA<AiUnavailableException>());
    expect(ApiException.fromDio(httpError(429, err('AI_QUOTA_EXHAUSTED'))), isA<AiQuotaException>());
    expect(ApiException.fromDio(httpError(429, err('AI_USER_LIMIT_REACHED'))), isA<AiQuotaException>());
    expect(ApiException.fromDio(httpError(401, err('UNAUTHENTICATED'))), isA<UnauthenticatedException>());
    final other = ApiException.fromDio(httpError(409, err('CURRENCY_MISMATCH')));
    expect(other, isA<ServerException>().having((e) => e.code, 'code', 'CURRENCY_MISMATCH'));
    expect(ApiException.fromDio(httpError(500, 'not json')), isA<ServerException>());
  });

  test('timeouts and connection failures are typed network errors', () {
    final o = RequestOptions(path: '/x');
    for (final t in [DioExceptionType.connectionTimeout, DioExceptionType.receiveTimeout]) {
      expect(ApiException.fromDio(DioException(requestOptions: o, type: t)), const TypeMatcher<NetworkException>());
      expect((ApiException.fromDio(DioException(requestOptions: o, type: t)) as NetworkException).timeout, isTrue);
    }
    final offline = ApiException.fromDio(DioException(requestOptions: o, type: DioExceptionType.connectionError));
    expect((offline as NetworkException).timeout, isFalse);
  });

  test('error text is localized and never the server English message', () {
    final km = AppLocalizationsKm();
    final en = AppLocalizationsEn();
    expect(apiErrorText(km, const AiQuotaException('AI_QUOTA_EXHAUSTED')), km.errorAiQuota);
    expect(apiErrorText(en, const NetworkException(timeout: true)), en.errorTimeout);
    expect(apiErrorText(en, const ServerException('SOMETHING_NEW', 500)), en.errorGeneric);
    expect(km.errorAiQuota, isNot(en.errorAiQuota));
  });
}
