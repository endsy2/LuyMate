import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import '../../../core/audio/wav.dart';

const voiceSampleRate = 16000;
const maxVoiceDuration = Duration(seconds: 60);

class VoiceClip {
  const VoiceClip(this.wav, this.durationMs);
  final Uint8List wav;
  final int durationMs;
}

/// Records 16 kHz mono PCM into memory (never to disk) and returns it as WAV.
/// The caller enforces [maxVoiceDuration].
class VoiceRecorder {
  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _sub;
  BytesBuilder _pcm = BytesBuilder(copy: false);

  Future<bool> hasPermission() => (_recorder ??= AudioRecorder()).hasPermission();

  Future<void> start() async {
    final recorder = _recorder ??= AudioRecorder();
    _pcm = BytesBuilder(copy: false);
    final stream = await recorder.startStream(
      const RecordConfig(encoder: AudioEncoder.pcm16bits, sampleRate: voiceSampleRate, numChannels: 1),
    );
    _sub = stream.listen(_pcm.add);
  }

  Future<VoiceClip> stop() async {
    await _recorder?.stop();
    await _sub?.cancel();
    final pcm = _pcm.takeBytes();
    return VoiceClip(pcm16ToWav(pcm, sampleRate: voiceSampleRate), pcm16DurationMs(pcm.length, voiceSampleRate));
  }

  Future<void> cancel() async {
    await _recorder?.cancel();
    await _sub?.cancel();
    _pcm.clear();
  }

  Future<void> dispose() async => _recorder?.dispose();
}

final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final r = VoiceRecorder();
  ref.onDispose(r.dispose);
  return r;
});
