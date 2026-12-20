# LM-071 — Play TTS audio in the app with mute toggle

| Field | Value |
|---|---|
| Ticket ID | LM-071 |
| Epic | EPIC 08 — Khmer Text-to-Speech |
| Priority | P0 |
| Size | S |
| Status | done |
| Recommended agents | flutter-engineer |
| Parallel with | — |

## Objective
Spoken replies play automatically (if enabled) using just_audio.

## Background
Vertical slice step 8 (client).

## Scope
- Decode base64 WAV, play from memory
- Voice on/off setting (default on)
- Text always visible

## Out of scope
- Streaming audio

## Dependencies
- LM-050
- LM-070

## Acceptance criteria
- [x] Audio plays for a response with `audio` (integration test with fake player)
- [x] Mute prevents playback and sends voiceReply=false
- [x] audioError shows text only without error dialog

## Technical requirements
- No audio persisted to disk beyond a temp cache cleared after playback
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/features/assistant/**`
- `apps/mobile/lib/core/audio/**`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Audio plays for a response with `audio` (fake player) | `apps/mobile/test/features/assistant/assistant_screen_test.dart` "a reply with audio plays once through the player" (played once, not again on rebuild) | MET |
| Mute prevents playback and sends voiceReply=false | test "mute stops playback and sends voiceReply=false"; speaker button in the app bar | MET |
| audioError → text only, no dialog | test "audioError shows the text and a note, no dialog" | MET |
| No audio persisted | WAV decoded from base64 and played from memory (`StreamAudioSource`); nothing written to disk | MET |

Files: `application/audio_playback.dart`, `presentation/audio_reply_button.dart`, `voiceReplyProvider` (default on; not yet
persisted across restarts — LM-013 stores settings).
Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (31/31). Runtime: emulator `luymate_pixel` + local API (mock AI), driven with adb. Runtime: confirm reply showed the play button with the mock WAV.
