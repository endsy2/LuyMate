import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../application/assistant_controller.dart';
import '../application/audio_playback.dart';
import '../data/models/assistant_models.dart';

/// Replay button for a spoken reply. With [autoplay], plays once when first shown, unless muted.
class AudioReplyButton extends ConsumerStatefulWidget {
  const AudioReplyButton({super.key, required this.audio, this.autoplay = false});
  final AudioPayload audio;
  final bool autoplay;

  @override
  ConsumerState<AudioReplyButton> createState() => _AudioReplyButtonState();
}

class _AudioReplyButtonState extends ConsumerState<AudioReplyButton> {
  @override
  void initState() {
    super.initState();
    if (!widget.autoplay) return;
    final played = ref.read(autoplayedAudioProvider);
    final id = '${widget.audio.base64.length}:${widget.audio.base64.hashCode}';
    if (ref.read(voiceReplyProvider) && played.add(id)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _play());
    }
  }

  Future<void> _play() async {
    try {
      await ref.read(audioPlaybackProvider).play(widget.audio);
    } catch (_) {
      // Text is always shown; a playback failure needs no dialog.
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).playReply,
    icon: const Icon(Icons.play_circle_outline),
    onPressed: _play,
  );
}
