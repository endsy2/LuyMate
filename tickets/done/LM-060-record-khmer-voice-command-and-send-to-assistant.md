# LM-060 — Record Khmer voice command and send to /assistant/voice

| Field | Value |
|---|---|
| Ticket ID | LM-060 |
| Epic | EPIC 07 — Khmer Voice Input |
| Priority | P0 |
| Size | M |
| Status | done |
| Recommended agents | flutter-engineer, qa-engineer |
| Parallel with | — |

## Objective
Hold-to-talk records audio and sends it to the API; the preview appears.

## Background
Vertical slice steps 1–3.

## Scope
- `record` package: WAV 16 kHz mono (or AAC-LC m4a), max 60 s, microphone permission (Android/iOS)
- Multipart upload with durationMs, locale, voiceReply
- Show transcript + preview (reuse LM-050)

## Out of scope
- Waveform visuals

## Dependencies
- LM-050

## Acceptance criteria
- [x] Recording stops automatically at 60 s
- [x] Upload sends `audio`, `durationMs`, `locale` fields (test with fake Dio)
- [x] Permission denied shows a Khmer explanation and manual entry
- [x] On Android emulator with mock API, a recording yields the km-001 preview

## Technical requirements
- Delete local temp file after upload; never persist audio
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/features/assistant/**`
- `apps/mobile/android/app/src/main/AndroidManifest.xml`
- `apps/mobile/ios/Runner/Info.plist`

## Risks
- Emulator microphone quirks

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Stops automatically at 60 s | `apps/mobile/test/features/assistant/assistant_screen_test.dart` "recording stops and sends by itself at 60 s" (nothing at 59 s, stop + upload at 60 s) | MET |
| Upload sends `audio`, `durationMs`, `locale` (fake Dio) | test "upload sends audio, durationMs, locale and voiceReply fields" (FakeServer adapter) | MET |
| Permission denied → Khmer explanation + manual entry | test "permission denied explains in Khmer and offers manual entry" | MET |
| Emulator + mock API: recording yields km-001 preview | runtime: mic tapped, 2 s, stop → `POST /api/v1/assistant/voice 200` → transcript ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ + ចំណាយ ១២,០០០ ៛ (អាហារ) | MET |
| Never persist audio | 16 kHz mono PCM recorded to memory (`record` startStream), wrapped as WAV (`lib/core/audio/wav.dart`), dropped after upload; no file written | MET |

Files: `application/voice_recorder.dart`, `presentation/voice_input_button.dart`, `core/audio/wav.dart`; Android
`RECORD_AUDIO` + `INTERNET` permissions; iOS `NSMicrophoneUsageDescription` (km + en). iOS NOT VERIFIED (no Xcode).
Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (31/31). Runtime: emulator `luymate_pixel` + local API (mock AI), driven with adb.
