# LM-061 — Voice UX states and errors

| Field | Value |
|---|---|
| Ticket ID | LM-061 |
| Epic | EPIC 07 — Khmer Voice Input |
| Priority | P1 |
| Size | S |
| Status | done |
| Recommended agents | ui-ux-designer, flutter-engineer |
| Parallel with | — |

## Objective
Clear recording/uploading/thinking/error states.

## Background
—

## Scope
- States + haptics + cancel

## Out of scope
- —

## Dependencies
- LM-060

## Acceptance criteria
- [x] Each state has a Khmer label and accessible semantics
- [x] Errors 413/415/503 map to specific Khmer messages

## Technical requirements
- —
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/features/assistant/**`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Each state has a Khmer label and accessible semantics | idle: tooltip និយាយ; recording: live-region label កំពុងថត… N វិនាទី (Khmer digits) + cancel/stop tooltips; sending: semantics label កំពុងផ្ញើសំឡេង…; tests "record → stop…" and "cancel discards the recording"; runtime label seen on emulator | MET |
| 413/415/503 → specific Khmer messages | test "413/415/503 map to specific Khmer messages" (AUDIO_TOO_LARGE, UNSUPPORTED_AUDIO, AI_UNAVAILABLE — three different strings) | MET |
| Haptics + cancel | medium haptic on start, light on stop (non-blocking); cancel discards the clip (test) | MET |
| Too-short clips | < 0.5 s is not sent; Khmer hint shown | MET |

Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (31/31). Runtime: emulator `luymate_pixel` + local API (mock AI), driven with adb.
