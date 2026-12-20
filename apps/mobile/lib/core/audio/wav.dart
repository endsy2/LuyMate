import 'dart:typed_data';

/// Wraps 16-bit little-endian mono PCM in a WAV container (44-byte header).
Uint8List pcm16ToWav(Uint8List pcm, {required int sampleRate, int channels = 1}) {
  final header = ByteData(44);
  final byteRate = sampleRate * channels * 2;
  void ascii(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      header.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  header.setUint32(4, 36 + pcm.length, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little); // PCM
  header.setUint16(22, channels, Endian.little);
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, byteRate, Endian.little);
  header.setUint16(32, channels * 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  header.setUint32(40, pcm.length, Endian.little);
  return Uint8List.fromList([...header.buffer.asUint8List(), ...pcm]);
}

/// Duration of [pcmBytes] of 16-bit mono PCM at [sampleRate], in milliseconds.
int pcm16DurationMs(int pcmBytes, int sampleRate) => pcmBytes * 1000 ~/ (sampleRate * 2);
