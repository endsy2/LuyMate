// LM-140: the vertical slice on a device/emulator against a real local API (mock AI, no paid calls).
// Run with scripts/e2e.sh (starts an isolated local API, then this test on the emulator).
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:luymate/app/app.dart';
import 'package:luymate/core/audio/wav.dart';
import 'package:luymate/features/assistant/application/audio_playback.dart';
import 'package:luymate/features/assistant/application/voice_recorder.dart';
import 'package:luymate/features/assistant/data/models/assistant_models.dart';
import 'package:material_ui/material_ui.dart';

/// The microphone is replaced by one second of silence: the mock AI turns any audio into the km-001 sentence.
/// Everything else (sign-in, upload, preview, confirm, daily total, spoken reply) is the real app and API.
class SilentRecorder extends VoiceRecorder {
  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<void> start() async {}
  @override
  Future<VoiceClip> stop() async => VoiceClip(pcm16ToWav(Uint8List(32000), sampleRate: voiceSampleRate), 1000);
  @override
  Future<void> cancel() async {}
}

class RecordingPlayback extends AudioPlayback {
  final played = <AudioPayload>[];
  @override
  Future<void> play(AudioPayload audio) async => played.add(audio);
}

Future<void> settle(WidgetTester tester, {Duration max = const Duration(seconds: 15)}) async {
  final end = DateTime.now().add(max);
  do {
    await tester.pump(const Duration(milliseconds: 200));
  } while (tester.binding.hasScheduledFrame && DateTime.now().isBefore(end));
}

Future<void> waitFor(WidgetTester tester, Finder finder, {Duration max = const Duration(seconds: 20)}) async {
  final end = DateTime.now().add(max);
  while (finder.evaluate().isEmpty && DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 250));
  }
  expect(finder, findsWidgets);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('voice → preview → confirm → daily total → spoken reply', (tester) async {
    await const FlutterSecureStorage().deleteAll(); // fresh install: new device, new account, default wallets
    final playback = RecordingPlayback();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          voiceRecorderProvider.overrideWithValue(SilentRecorder()),
          audioPlaybackProvider.overrideWithValue(playback),
        ],
        child: const LuyMateApp(),
      ),
    );
    await waitFor(tester, find.text('ចំណាយថ្ងៃនេះ'));
    await waitFor(tester, find.text('០ ៛'));

    await tester.tap(find.byKey(const ValueKey('open-assistant')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('voice-start')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('voice-stop')));
    await waitFor(tester, find.text('ចំណាយ ១២,០០០ ៛ (អាហារ)'));
    expect(find.text('ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('confirm-1')));
    await waitFor(tester, find.textContaining('បានរក្សាទុក ១ ប្រតិបត្តិការ'));
    expect(playback.played, isNotEmpty, reason: 'spoken confirmation audio was returned and played');
    expect(playback.played.last.mimeType, 'audio/wav');

    // Not pageBack(): it looks for the English "Back" tooltip, and the app runs in Khmer.
    await tester.tap(find.byTooltip('ថយក្រោយ'));
    await waitFor(tester, find.text('១២,០០០ ៛'));
  });
}
