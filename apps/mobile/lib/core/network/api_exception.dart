import 'package:dio/dio.dart';

import '../../l10n/app_localizations.dart';

/// Every failed API call surfaces as one of these, never as a raw [DioException].
sealed class ApiException implements Exception {
  const ApiException();

  /// Maps the server's `{ "error": { "code", "message" } }` body and transport failures.
  factory ApiException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkException(timeout: true);
      case DioExceptionType.connectionError:
        return const NetworkException(timeout: false);
      default:
        break;
    }
    final status = e.response?.statusCode;
    final body = e.response?.data;
    final code = body is Map && body['error'] is Map ? (body['error'] as Map)['code'] as String? : null;
    if (status == null) return const NetworkException(timeout: false);
    return ApiException.fromCode(code ?? 'HTTP_$status', status);
  }

  factory ApiException.fromCode(String code, int status) => switch (code) {
    'UNAUTHENTICATED' || 'REFRESH_TOKEN_REUSED' => UnauthenticatedException(code),
    'AI_UNAVAILABLE' || 'AI_DISABLED' || 'AI_RATE_LIMITED' || 'AI_INVALID_OUTPUT' => AiUnavailableException(code),
    'AI_QUOTA_EXHAUSTED' || 'AI_USER_LIMIT_REACHED' => AiQuotaException(code),
    _ => ServerException(code, status),
  };
}

final class NetworkException extends ApiException {
  const NetworkException({required this.timeout});
  final bool timeout;
}

final class UnauthenticatedException extends ApiException {
  const UnauthenticatedException(this.code);
  final String code;
}

final class AiUnavailableException extends ApiException {
  const AiUnavailableException(this.code);
  final String code;
}

final class AiQuotaException extends ApiException {
  const AiQuotaException(this.code);
  final String code;
}

/// Any other server error; [code] is the server's stable machine-readable code.
final class ServerException extends ApiException {
  const ServerException(this.code, this.status);
  final String code;
  final int status;
}

/// Runs [call] and converts transport/HTTP failures into [ApiException].
Future<T> guardApi<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    throw ApiException.fromDio(e);
  } on TypeError {
    // The response did not match the expected shape (e.g. a newer server): never crash the caller.
    throw const ServerException('BAD_RESPONSE', 0);
  } on FormatException {
    throw const ServerException('BAD_RESPONSE', 0);
  } on ArgumentError {
    throw const ServerException('BAD_RESPONSE', 0);
  }
}

/// User-facing text for an error, in the current locale (never the server's English message).
String apiErrorText(AppLocalizations l10n, Object error) => switch (error) {
  NetworkException(timeout: true) => l10n.errorTimeout,
  NetworkException() => l10n.errorNetwork,
  UnauthenticatedException() => l10n.errorUnauthenticated,
  AiUnavailableException() => l10n.errorAiUnavailable,
  AiQuotaException() => l10n.errorAiQuota,
  ServerException(code: 'DRAFT_EXPIRED') => l10n.errorDraftExpired,
  ServerException(code: 'AUDIO_TOO_LARGE') => l10n.errorAudioTooLarge,
  ServerException(code: 'UNSUPPORTED_AUDIO') => l10n.errorAudioUnsupported,
  ServerException(code: 'CURRENCY_MISMATCH') => l10n.errorCurrencyMismatch,
  ServerException(code: 'VALIDATION_ERROR') => l10n.errorValidation,
  _ => l10n.errorGeneric,
};
