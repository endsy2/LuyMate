import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../app/refresh.dart';
import '../../settings/application/locale_controller.dart';
import '../data/assistant_repository.dart';
import '../data/models/assistant_models.dart';

enum DraftStatus { pending, editing, confirming, confirmed, expired, discarded }

/// One line in the conversation: the user's words, an assistant reply, or an error.
class ChatEntry {
  const ChatEntry.user(this.text) : fromUser = true, response = null, draftStatus = null, error = null, audio = null;
  const ChatEntry.reply(AssistantResponse this.response, {this.draftStatus})
    : fromUser = false,
      text = null,
      error = null,
      audio = null;
  const ChatEntry.confirmed(this.text, {this.audio})
    : fromUser = false,
      response = null,
      draftStatus = null,
      error = null;
  const ChatEntry.error(ApiException this.error)
    : fromUser = false,
      text = null,
      response = null,
      draftStatus = null,
      audio = null;

  const ChatEntry._(this.fromUser, this.text, this.response, this.draftStatus, this.error, this.audio);

  final bool fromUser;
  final String? text;
  final AssistantResponse? response;
  final DraftStatus? draftStatus;
  final ApiException? error;
  final AudioPayload? audio;

  ChatEntry withDraft(DraftStatus status, {Draft? draft}) =>
      ChatEntry._(fromUser, text, draft == null ? response : response!.copyWith(draft: draft), status, error, audio);

  /// AI down or out of quota: the screen offers manual entry instead.
  bool get offersManualEntry => error is AiUnavailableException || error is AiQuotaException;
}

class AssistantState {
  const AssistantState({this.entries = const [], this.sending = false});
  final List<ChatEntry> entries;
  final bool sending;

  AssistantState copyWith({List<ChatEntry>? entries, bool? sending}) =>
      AssistantState(entries: entries ?? this.entries, sending: sending ?? this.sending);
}

/// Speak replies aloud (LM-071 mute toggle). Default on.
class VoiceReplyController extends Notifier<bool> {
  @override
  bool build() => true;
  void set(bool value) => state = value;
}

final voiceReplyProvider = NotifierProvider<VoiceReplyController, bool>(VoiceReplyController.new);

class AssistantController extends Notifier<AssistantState> {
  @override
  AssistantState build() => const AssistantState();

  AssistantRepository get _repo => ref.read(assistantRepositoryProvider);
  String get _locale => ref.read(localeControllerProvider).languageCode;

  void _add(ChatEntry e) => state = state.copyWith(entries: [...state.entries, e]);

  void _replace(int index, ChatEntry e) {
    final list = [...state.entries];
    list[index] = e;
    state = state.copyWith(entries: list);
  }

  Future<void> send(String text) =>
      _run(text, () => _repo.chat(text.trim(), locale: _locale, voiceReply: ref.read(voiceReplyProvider)));

  /// Shared by text, voice and receipt requests: one request at a time.
  Future<void> _run(String? userText, Future<AssistantResponse> Function() call) async {
    final r = ref; // `ref` points to the new session after a reset; this one becomes unmounted
    if (state.sending || (userText != null && userText.trim().isEmpty)) return;
    if (userText != null) _add(ChatEntry.user(userText.trim()));
    state = state.copyWith(sending: true);
    try {
      final res = await call();
      if (!r.mounted) return;
      if (res.transcript != null && userText == null) _add(ChatEntry.user(res.transcript!));
      _add(ChatEntry.reply(res, draftStatus: res.draft == null ? null : DraftStatus.pending));
    } on ApiException catch (e) {
      if (r.mounted) _add(ChatEntry.error(e));
    } finally {
      if (r.mounted) state = state.copyWith(sending: false);
    }
  }

  Future<void> sendRequest(
    Future<AssistantResponse> Function(AssistantRepository repo, String locale, bool voiceReply) call,
  ) => _run(null, () => call(_repo, _locale, ref.read(voiceReplyProvider)));

  /// Sends the confirm once: further taps while confirming, or after success, do nothing.
  Future<void> confirm(int index) async {
    final r = ref;
    final entry = state.entries[index];
    if (entry.draftStatus != DraftStatus.pending) return;
    _replace(index, entry.withDraft(DraftStatus.confirming));
    try {
      final saved = await _repo.confirm(
        entry.response!.draft!.id,
        locale: _locale,
        voiceReply: ref.read(voiceReplyProvider),
      );
      if (!r.mounted) return;
      // replayed == true means it was already saved: still success.
      _replace(index, state.entries[index].withDraft(DraftStatus.confirmed));
      _add(ChatEntry.confirmed(saved.message.text, audio: saved.audio));
      invalidateMoneyViews(ref.invalidate);
    } on ApiException catch (e) {
      if (!r.mounted) return;
      if (e is ServerException && e.code == 'DRAFT_EXPIRED') {
        _replace(index, state.entries[index].withDraft(DraftStatus.expired));
      } else {
        _replace(index, state.entries[index].withDraft(DraftStatus.pending));
        _add(ChatEntry.error(e));
      }
    }
  }

  /// Drops a pending draft without saving anything. There is no server call: drafts expire there on their own.
  void discard(int index) {
    final entry = state.entries[index];
    if (entry.draftStatus != DraftStatus.pending) return;
    _replace(index, entry.withDraft(DraftStatus.discarded));
  }

  /// LM-051: save edited items of a pending draft.
  Future<void> editDraft(int index, List<DraftTransaction> items) async {
    final r = ref;
    final entry = state.entries[index];
    if (entry.draftStatus != DraftStatus.pending) return;
    _replace(index, entry.withDraft(DraftStatus.editing));
    try {
      final draft = await _repo.updateDraft(entry.response!.draft!.id, items, locale: _locale);
      if (!r.mounted) return;
      _replace(index, state.entries[index].withDraft(DraftStatus.pending, draft: draft));
    } on ApiException catch (e) {
      if (!r.mounted) return;
      if (e is ServerException && e.code == 'DRAFT_EXPIRED') {
        _replace(index, state.entries[index].withDraft(DraftStatus.expired));
      } else {
        _replace(index, state.entries[index].withDraft(DraftStatus.pending));
        _add(ChatEntry.error(e));
      }
      rethrow;
    }
  }
}

final assistantControllerProvider = NotifierProvider<AssistantController, AssistantState>(AssistantController.new);
