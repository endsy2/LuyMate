# LM-005 — Bundle Noto Sans Khmer and verify Khmer typography

| Field | Value |
|---|---|
| Ticket ID | LM-005 |
| Epic | EPIC 01 — Project Foundation |
| Priority | P0 |
| Size | S |
| Status | done |
| Recommended agents | ui-ux-designer, flutter-engineer |
| Parallel with | LM-006 |

## Objective
Khmer text renders consistently with Noto Sans Khmer and comfortable line height on all screens.

## Background
Font is referenced in the theme but not bundled (KI-02).

## Scope
- Add NotoSansKhmer Regular/Bold (SIL OFL) under `assets/fonts/` with the license file
- Enable `fonts:` in pubspec
- Golden or widget test that the theme uses the family

## Out of scope
- Custom icon set

## Dependencies
- LM-004

## Acceptance criteria
- [x] Font files and OFL license committed
- [x] `ThemeData.textTheme.bodyMedium.fontFamily == 'NotoSansKhmer'` (test)
- [x] Home and settings screens show no clipped Khmer glyphs at 200% text scale (screenshot evidence)

## Technical requirements
- Download only from the official Google Fonts / Noto repository (user approves the download)
- Khmer: Core of this ticket.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/assets/fonts/**`
- `apps/mobile/pubspec.yaml`
- `apps/mobile/test/theme_test.dart`

## Risks
- Font size increases APK size (~200 KB)

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Font files and OFL licence in the repo | `apps/mobile/assets/fonts/NotoSansKhmer-{Regular,Bold}.ttf` + `OFL.txt` from github.com/notofonts (official Noto release site; SHA-256 Regular e66675f2…, Bold 17e5bb51…; download approved by the user) | MET (commit pending approval) |
| `bodyMedium.fontFamily == 'NotoSansKhmer'` | `apps/mobile/test/core/theme_test.dart` (light + dark, line height ≥ 1.5; files declared in pubspec) | MET |
| No clipped Khmer at 200 % text scale | emulator at `font_scale 2.0`: `apps/mobile/build/lm005-home-200.png`, `lm005-settings-200.png` — stacked vowels/subscripts intact, long lines wrap | MET |

Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
