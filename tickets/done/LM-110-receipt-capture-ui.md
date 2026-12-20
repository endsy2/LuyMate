# LM-110 — Receipt capture UI

| Field | Value |
|---|---|
| Ticket ID | LM-110 |
| Epic | EPIC 12 — Receipt Scanning |
| Priority | P1 |
| Size | M |
| Status | done |
| Recommended agents | flutter-engineer |
| Parallel with | — |

## Objective
Photograph or pick a receipt and get a draft preview.

## Background
API endpoint exists (no storage).

## Scope
- image_picker, compress to ≤ 5 MB JPEG
- Upload to /assistant/receipt; reuse preview card

## Out of scope
- Storage (LM-111)

## Dependencies
- LM-050

## Acceptance criteria
- [x] Images > 5 MB are compressed before upload
- [x] Preview appears for the mock receipt
- [x] Camera permission denial handled in Khmer

## Technical requirements
- Temp file deleted after upload
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/features/receipts/**`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Images > 5 MB compressed before upload | picker re-encodes JPEG ≤ 2048 px, quality 80 (test checks the parameters); anything still > 5 MB is refused, not uploaded (test) | MET |
| Preview for the mock receipt | assistant test "a photographed receipt is uploaded and shows the preview" | MET |
| Camera permission denial in Khmer | test "camera permission denial is explained in Khmer with manual entry" | MET |

Runtime camera on the emulator NOT VERIFIED (widget tests with a fake picker). Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
