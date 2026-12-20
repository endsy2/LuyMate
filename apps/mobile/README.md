# LuyMate mobile (Flutter)

Android-first, iOS-compatible Flutter app (iOS not built yet, see KI-18). See the root `README.md` and `AGENTS.md`.

## First-time setup

`android/` and `ios/` are already generated. With Flutter stable and the Android SDK installed:

```bash
cd apps/mobile
flutter pub get
```

## Run and check

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8787   # Android emulator -> local API
flutter analyze
flutter test
```

Code generation (Freezed, json_serializable, Drift) runs with
`dart run build_runner build --delete-conflicting-outputs` after changing an annotated class. The generated files are kept in
the repository, so CI does not need that step.
