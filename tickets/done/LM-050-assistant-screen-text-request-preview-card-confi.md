# LM-050 — Assistant screen: text request, preview card, confirm

| Field | Value |
|---|---|
| Ticket ID | LM-050 |
| Epic | EPIC 06 — AI Assistant and Intent Recognition |
| Priority | P0 |
| Size | M |
| Status | done |
| Recommended agents | ui-ux-designer, flutter-engineer, qa-engineer |
| Parallel with | — |

## Objective
Users type a request, see the preview or answer, and confirm drafts.

## Background
API is done (LM-003). Vertical slice steps 4–5.

## Scope
- Chat-style screen calling /assistant/chat
- Preview card listing each draft item; Confirm button → /assistant/confirm
- Clarification and answer rendering
- AI_UNAVAILABLE/AI_QUOTA_EXHAUSTED → offer manual entry

## Out of scope
- Voice (LM-060)
- Editing items (LM-051)

## Dependencies
- LM-006
- LM-011
- LM-020

## Acceptance criteria
- [x] Preview for km-001 shows ចំណាយ ១២,០០០ ៛ (អាហារ) (widget test with fake repository)
- [x] Confirm is sent once even on double tap; replayed=true treated as success
- [x] Expired draft (410) shows a retry message
- [x] Each currency shown separately

## Technical requirements
- Repository in features/assistant/data; state in application layer
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/features/assistant/**`
- `apps/mobile/test/features/assistant/**`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| km-001 preview shows ចំណាយ ១២,០០០ ៛ (អាហារ) | `apps/mobile/test/features/assistant/assistant_screen_test.dart` "km-001 preview…" (fake repository); runtime: voice → ចំណាយ ១២,០០០ ៛ (អាហារ) | MET |
| Confirm sent once on double tap; replayed=true is success | test "confirm is sent once on double tap…" (1 call; replayed → Saved); controller ignores non-pending drafts and the button is disabled while confirming; runtime: one `POST /assistant/confirm 200` | MET |
| Expired draft (410) → retry message | test "expired draft (410) shows a retry message" | MET |
| Each currency shown separately | test (KHR and USD lines); runtime: ចំណាយ $២.០០ (ភេសជ្ជៈ) and ចំណាយ ៨,០០០ ៛ (អាហារ) on separate lines | MET |
| AI_UNAVAILABLE / AI_QUOTA_EXHAUSTED → manual entry | test "AI unavailable or out of quota offers manual entry" | MET |

Files: `lib/features/assistant/{data/assistant_repository.dart,application/assistant_controller.dart,presentation/assistant_screen.dart}`,
`lib/core/categories/category_names.dart`, route `/assistant`, home button, ARB strings.
Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (31/31). Runtime: emulator `luymate_pixel` + local API (mock AI), driven with adb. Typed en-001 → preview → Confirm → Khmer confirmation with audio.
