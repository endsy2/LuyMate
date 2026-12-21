import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'models/assistant_models.dart';

/// Calls /api/v1/assistant/*. Every method throws [ApiException] on failure.
class AssistantRepository {
  AssistantRepository(this._dio);
  final Dio _dio;

  Future<AssistantResponse> chat(String message, {required String locale, bool voiceReply = false}) =>
      guardApi(() async {
        final res = await _dio.post<Map<String, dynamic>>(
          '/api/v1/assistant/chat',
          data: {'message': message, 'locale': locale, 'voiceReply': voiceReply},
        );
        return AssistantResponse.fromJson(res.data!);
      });

  Future<AssistantResponse> voice(
    Uint8List audio, {
    required String filename,
    required int durationMs,
    required String locale,
    bool voiceReply = false,
  }) => guardApi(() async {
    final form = FormData.fromMap({
      'audio': MultipartFile.fromBytes(audio, filename: filename),
      'durationMs': '$durationMs',
      'locale': locale,
      'voiceReply': '$voiceReply',
    });
    final res = await _dio.post<Map<String, dynamic>>('/api/v1/assistant/voice', data: form);
    return AssistantResponse.fromJson(res.data!);
  });

  /// [store] is the user's explicit consent to keep the photo on the server (LM-111); off by default.
  Future<AssistantResponse> receipt(
    Uint8List image, {
    required String filename,
    required String locale,
    bool store = false,
  }) => guardApi(() async {
    final form = FormData.fromMap({
      'image': MultipartFile.fromBytes(image, filename: filename),
      'locale': locale,
      'voiceReply': 'false',
      'store': '$store',
    });
    final res = await _dio.post<Map<String, dynamic>>('/api/v1/assistant/receipt', data: form);
    return AssistantResponse.fromJson(res.data!);
  });

  Future<ConfirmResult> confirm(String draftId, {required String locale, bool voiceReply = false}) =>
      guardApi(() async {
        final res = await _dio.post<Map<String, dynamic>>(
          '/api/v1/assistant/confirm',
          data: {'draftId': draftId, 'locale': locale, 'voiceReply': voiceReply},
        );
        return ConfirmResult.fromJson(res.data!);
      });

  /// LM-051: replace a pending draft's items after the user edits them. Returns the updated draft.
  Future<Draft> updateDraft(String draftId, List<DraftTransaction> items, {required String locale}) =>
      guardApi(() async {
        final res = await _dio.patch<Map<String, dynamic>>(
          '/api/v1/assistant/drafts/$draftId',
          data: {
            'transactions': [for (final t in items) t.toJson()],
            'locale': locale,
          },
        );
        final body = res.data!;
        return Draft.fromJson((body['draft'] ?? body) as Map<String, dynamic>);
      });
}

final assistantRepositoryProvider = Provider<AssistantRepository>((ref) => AssistantRepository(ref.watch(dioProvider)));
