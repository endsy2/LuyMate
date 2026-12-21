import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../l10n/app_localizations.dart';
import '../application/assistant_controller.dart';
import '../application/voice_recorder.dart';

enum VoiceState { idle, recording, sending }

/// Tap to record, tap again to send; a cancel button discards the recording. Stops itself at 60 s.
class VoiceInputButton extends ConsumerStatefulWidget {
  const VoiceInputButton({super.key});

  @override
  ConsumerState<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends ConsumerState<VoiceInputButton> {
  VoiceState _state = VoiceState.idle;
  final _elapsed = Stopwatch();
  Timer? _tick;
  Timer? _limit;

  /// Read once while mounted: `ref` cannot be used after dispose, but cleanup still needs the recorder.
  late final VoiceRecorder _recorder = ref.read(voiceRecorderProvider);

  @override
  void dispose() {
    _tick?.cancel();
    _limit?.cancel();
    if (_state == VoiceState.recording) unawaited(_recorder.cancel());
    super.dispose();
  }

  bool _starting = false;

  Future<void> _start() async {
    if (_starting || _state != VoiceState.idle) return;
    _starting = true;
    final recorder = _recorder;
    try {
      final l10n = AppLocalizations.of(context);
      if (!await recorder.hasPermission()) {
        if (mounted) await _explainPermission(l10n);
        return;
      }
      if (!mounted) return;
      unawaited(HapticFeedback.mediumImpact());
      await recorder.start();
      if (!mounted) {
        await recorder.cancel(); // the screen closed while the mic was starting
        return;
      }
      _beginRecording();
    } finally {
      _starting = false;
    }
  }

  void _beginRecording() {
    _limit = Timer(maxVoiceDuration, _stopAndSend); // stops by itself at 60 s
    _elapsed
      ..reset()
      ..start();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    setState(() => _state = VoiceState.recording);
  }

  Future<void> _stopAndSend() async {
    if (_state != VoiceState.recording) return;
    final clip = await _recorder.stop();
    if (!mounted) return; // the screen closed while stopping: drop the clip
    await _send(clip);
  }

  Future<void> _send(VoiceClip clip) async {
    if (_state != VoiceState.recording) return;
    _limit?.cancel();
    _tick?.cancel();
    _elapsed.stop();
    unawaited(HapticFeedback.lightImpact());
    if (clip.durationMs < 500) {
      setState(() => _state = VoiceState.idle);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).voiceTooShort)));
      }
      return;
    }
    setState(() => _state = VoiceState.sending);
    // The clip lives only in memory and is dropped after this call.
    await ref
        .read(assistantControllerProvider.notifier)
        .sendRequest(
          (repo, locale, voiceReply) => repo.voice(
            clip.wav,
            filename: 'voice.wav',
            durationMs: clip.durationMs,
            locale: locale,
            voiceReply: voiceReply,
          ),
        );
    if (mounted) setState(() => _state = VoiceState.idle);
  }

  Future<void> _cancel() async {
    _limit?.cancel();
    _tick?.cancel();
    _elapsed.stop();
    await _recorder.cancel();
    if (mounted) setState(() => _state = VoiceState.idle);
  }

  Future<void> _explainPermission(AppLocalizations l10n) => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.micPermissionTitle),
      content: Text(l10n.micPermissionBody),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.close)),
        FilledButton(
          onPressed: () {
            Navigator.pop(ctx);
            context.push('/transactions/new');
          },
          child: Text(l10n.enterManually),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final busy = ref.watch(assistantControllerProvider.select((s) => s.sending));
    switch (_state) {
      case VoiceState.recording:
        final secs = _elapsed.elapsed.inSeconds;
        final label = l10n.voiceRecording('${khmer ? toKhmerDigits('$secs') : secs}');
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Waveform(seed: secs),
            const SizedBox(width: 6),
            Flexible(
              child: Semantics(liveRegion: true, child: Text(label, key: const ValueKey('voice-recording'))),
            ),
            IconButton(tooltip: l10n.cancel, icon: const Icon(Icons.close), onPressed: _cancel),
            IconButton(
              key: const ValueKey('voice-stop'),
              tooltip: l10n.voiceStopAndSend,
              color: Theme.of(context).colorScheme.error,
              icon: const Icon(Icons.stop_circle),
              onPressed: _stopAndSend,
            ),
          ],
        );
      case VoiceState.sending:
        return Semantics(
          label: l10n.voiceSending,
          child: const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        );
      case VoiceState.idle:
        return IconButton.filledTonal(
          key: const ValueKey('voice-start'),
          tooltip: l10n.voiceStart,
          icon: const Icon(Icons.mic_rounded),
          onPressed: busy ? null : _start,
        );
    }
  }
}

/// Five bars that change height every second while recording. Implicit animations only,
/// so they settle between ticks (and tests can pumpAndSettle).
class _Waveform extends StatelessWidget {
  const _Waveform({required this.seed});

  final int seed;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final color = Theme.of(context).colorScheme.error;
    const pattern = [0.35, 0.8, 0.55, 1.0, 0.45, 0.7, 0.3, 0.9];
    return ExcludeSemantics(
      child: SizedBox(
        height: 24,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < 5; i++)
              AnimatedContainer(
                duration: still ? Duration.zero : const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                width: 4,
                // With reduce motion the bars stay still instead of moving every second.
                height: 24 * pattern[((still ? 0 : seed) + i * 3) % pattern.length],
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
              ),
          ],
        ),
      ),
    );
  }
}
