# LM-004 — Install Flutter, generate native folders, make mobile checks green

| Field | Value |
|---|---|
| Ticket ID | LM-004 |
| Epic | EPIC 01 — Project Foundation |
| Priority | P0 |
| Size | S |
| Status | review |
| Recommended agents | flutter-engineer, devops-engineer |
| Parallel with | LM-010, LM-020, LM-080, LM-070 |

## Objective
The Flutter shell builds and its tests pass on a real SDK; Android emulator shows the Khmer home screen.

## Background
The shell was hand-written without a Flutter SDK (KI-01).

## Scope
- Install Flutter stable (user-approved)
- `flutter create --platforms=android,ios --org com.luymate --project-name luymate .`
- `flutter pub get`, `gen-l10n`, `dart format`, fix analyzer/test issues
- Android emulator run against local API

## Out of scope
- iOS signing/build

## Dependencies
- None

## Acceptance criteria
- [x] `flutter analyze` reports 0 issues
- [x] `flutter test` passes (money + widget tests)
- [x] App launches on an Android emulator showing ចំណាយថ្ងៃនេះ and server status ដំណើរការ with `pnpm dev:api` running
- [ ] `android/` and `ios/` committed; no secrets or local.properties committed

## Technical requirements
- Keep `lib/`, `test/`, `pubspec.yaml` intact (`flutter create .` only adds missing files)
- minSdk compatible with `record` and `flutter_secure_storage`
- Khmer: Verify Khmer renders without tofu on the emulator.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`
- `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8787`

## Expected files
- `apps/mobile/android/**`
- `apps/mobile/ios/**`
- `apps/mobile/lib/**`
- `apps/mobile/pubspec.lock`

## Risks
- Package versions may need adjustment for the installed SDK

## Completion evidence
2026-12-18 (Claude Code):
- Flutter 3.50.1 stable / Dart 3.14.0 via `brew install --cask flutter`. Android SDK at `~/Library/Android/sdk`
  (cmdline-tools latest, platform-tools, build-tools 37.0.0, platforms;android-37.0).
- `flutter create --platforms=android,ios --org com.luymate --project-name luymate .`: 70 files written. Checksums
  confirm `lib/`, `test/`, `pubspec.yaml` unchanged; only `analysis_options.yaml` gained `build/**`, `android/**`,
  `ios/**` excludes. minSdk = `flutter.minSdkVersion` (24), enough for `record` and `flutter_secure_storage`.
- `flutter pub get` PASS; `flutter gen-l10n` PASS.
- `flutter test` PASS: 3 tests (money ×2, widget ×1).
- `flutter analyze` FAIL (exit 1): 8 infos, all `deprecated_member_use`. Flutter 3.47+ deprecates
  `package:flutter/material.dart` and `Global{Material,Cupertino}Localizations` in favour of the `material_ui` /
  `cupertino_ui` packages. Fix needs a new dependency → awaiting user decision.
- Android licenses accepted; `flutter doctor` Android toolchain PASS.
- Emulator run PASS: AVD `luymate_pixel` (Pixel 7, android-37.0 google_apis_playstore arm64), `flutter run
  --dart-define=API_BASE_URL=http://10.0.2.2:8787` with `pnpm dev:api` (mock AI): home shows ចំណាយថ្ងៃនេះ, $0.00 / 0 ៛,
  server status ដំណើរការ; Khmer renders without tofu (system font; Noto Sans Khmer bundling is LM-005).
- `dart format` not run; `android/`, `ios/` not committed (no commit approval).

2026-12-18 (Claude Code, continued):
- User approved the new dependencies: `material_ui ^1.14.0`, `cupertino_ui ^1.1.8` (`flutter pub add`). Imports in 5 lib
  files + `test/widget_test.dart` moved from `package:flutter/material.dart` to `package:material_ui/material_ui.dart`;
  `GlobalCupertinoLocalizations` from `cupertino_ui`, `GlobalWidgetsLocalizations` still from `flutter_localizations`.
- `flutter analyze` PASS: No issues found. `flutter test` PASS: 3/3. `dart format --line-length 120 --set-exit-if-changed lib test` PASS.
- Emulator `luymate_pixel` (Android 37, arm64) + `pnpm dev:api` equivalent (`wrangler dev --ip 0.0.0.0`):
  `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8787` built, installed and launched. Screenshot shows
  ចំណាយថ្ងៃនេះ, $0.00 / 0 ៛ and server status ដំណើរការ; Khmer renders without tofu (system font; Noto Sans Khmer is LM-005).
- `android/local.properties` is git-ignored (`android/.gitignore`). iOS build NOT VERIFIED: Xcode incomplete, no CocoaPods.
- Remaining criterion: commit `android/` and `ios/` — waiting for commit approval. Ticket in `review/` until then.

### 2026-12-20
User approved the first commit. Committed as `294a424`, after a secret scan (no keys, no files over 1 MB; `.dev.vars` and `local.properties` are git-ignored).
