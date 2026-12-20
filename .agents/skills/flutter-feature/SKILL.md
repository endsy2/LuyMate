---
name: flutter-feature
description: Build a LuyMate Flutter feature with feature-first layers (data/application/presentation), Riverpod 3, GoRouter, Dio and Khmer/English localization. Use for any screen or mobile feature.
---

# flutter-feature

## Purpose
Ship mobile features that are localized, testable and consistent with the design system.

## Activation criteria
New screen, flow, or mobile integration with the API.

## Required context
`apps/mobile/AGENTS.md`, `docs/api/API_CONTRACTS.md`, UI spec from ui-ux-designer if provided.

## Workflow
1. Create `lib/features/<feature>/{data,application,presentation}` as needed (only layers with code).
2. Data: repository using `dioProvider`; parse JSON into typed classes (Freezed/json_serializable when models grow).
3. Application: Riverpod `Notifier`/`AsyncNotifier`/`FutureProvider`; no business math on money beyond `Money` helpers.
4. Presentation: widgets using `AppLocalizations`; add strings to both ARB files (Khmer first).
5. Route in `lib/app/router.dart`.
6. Tests: widget test with provider overrides (Khmer default locale) + unit tests for logic.

## Project constraints
Never `double` for money; tokens only in secure storage; handle loading/empty/error/offline states.

## Verification
`cd apps/mobile && flutter gen-l10n && flutter analyze && flutter test`; run on an Android emulator for visual changes.

## Deliverables
Feature code, ARB entries (km + en), tests, screenshots/notes for UI.
