// StreamAudioSource is marked experimental, but it is just_audio's way to play bytes from memory
// on Android and iOS without writing a file; pinned by pubspec.lock.
// ignore_for_file: experimental_member_use

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models/assistant_models.dart';

/// Plays a reply's WAV straight from memory; nothing is written to disk.
class AudioPlayback {
  AudioPlayer? _player;

  Future<void> play(AudioPayload audio) async {
    final player = _player ??= AudioPlayer();
    await player.stop();
    await player.setAudioSource(_BytesSource(base64Decode(audio.base64), audio.mimeType));
    await player.play();
  }

  Future<void> stop() async => _player?.stop();

  Future<void> dispose() async => _player?.dispose();
}

class _BytesSource extends StreamAudioSource {
  _BytesSource(this._bytes, this._mime);
  final Uint8List _bytes;
  final String _mime;

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    final s = start ?? 0;
    final e = end ?? _bytes.length;
    return StreamAudioResponse(
      sourceLength: _bytes.length,
      contentLength: e - s,
      offset: s,
      stream: Stream.value(_bytes.sublist(s, e)),
      contentType: _mime,
    );
  }
}

final audioPlaybackProvider = Provider<AudioPlayback>((ref) {
  final p = AudioPlayback();
  ref.onDispose(p.dispose);
  return p;
});

/// Replies already auto-played, so rebuilds and scrolling never replay them.
final autoplayedAudioProvider = Provider<Set<String>>((ref) => <String>{});
