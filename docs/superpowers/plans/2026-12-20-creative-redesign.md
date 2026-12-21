# LuyMate Creative Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give every mobile screen a distinct Khmer-textile identity, a voice-first bottom bar, and one memorable element per screen, without changing behaviour.

**Architecture:** The design tokens and theme live in `lib/core/theme`. Drawn, reusable widgets live in `lib/core/ui`. A GoRouter `ShellRoute` adds the bottom bar. Each screen is then restyled using those pieces. Providers, repositories and API calls are not touched.

**Tech Stack:** Flutter 3.50, `material_ui`, Riverpod 3, GoRouter 18, `fl_chart` (already a dependency), CustomPainter, implicit animations.

**Spec:** `docs/superpowers/specs/2026-12-20-creative-redesign-design.md`

## Global Constraints
- No new packages and no image assets; everything is drawn in code.
- Import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.
- Every new string goes in both `lib/l10n/app_km.arb` and `app_en.arb`. Khmer is the default.
- Khmer text keeps a line height of at least 1.5, and text never sits in a fixed-height box.
- USD and KHR are never summed or shown as one total.
- Text contrast is at least 4.5:1 (WCAG AA) in light and dark mode, and touch targets are at least 48 px.
- Animations are skipped when `MediaQuery.disableAnimationsOf(context)` is true.
- Keep every existing key, tooltip and test text:
  - keys: `open-assistant`, `voice-start`, `voice-stop`, `voice-recording`, `confirm-1`, `saved-1`, `expired-1`,
    `assistant-input`, `assistant-send`, `receipt-button`, `today-USD`, `today-KHR`, `form-*`, `edit-*`, `wallet-*`,
    `chart-*`, `compare-KHR`, `category-food`, `budget-status-*`, `day-*`, `day-total-*`, `tx-*`;
  - the `Icons.settings_outlined` button on Home, and the `LinearProgressIndicator` on goals.
- No commits without the user's approval (AGENTS.md). The commit steps below are replaced by a single "ask the user" at the end.

## Review Focus
1. Large text (`textScaler` 2.0) on a 320-dp-wide screen: the coins, receipt card and bottom bar must not overflow or clip Khmer.
   Tests go in Tasks 4, 5 and 3.
2. Very long amounts (`៩៩៩,៩៩៩,៩៩៩ ៛`) in coins and receipt rows: the text shrinks or wraps and does not overflow (Tasks 2 and 4).
3. Dark mode: all the new colours stay readable (the contrast test in Task 1).
4. Reduce motion: count-up, stamp and lotus show their final state at once (Task 2).
5. Budgets over 100%: the ring shows full plus red, never above 1.0 (Task 2).

---

### Task 1: Palette and theme

**Files:**
- Create: `lib/core/theme/palette.dart`
- Modify: `lib/core/theme/app_theme.dart`
- Test: `test/core/theme_test.dart`

**Interfaces:**
- Produces:
  - `abstract final class LuyPalette` with `indigo`, `indigoDeep`, `saffron`, `lotus`, `jade` (income/ok), `amber` (warn),
    `chili` (over/error), `paper` (receipt), `ink`.
  - `double contrastRatio(Color a, Color b)`.
  - `AppTheme.light()` and `AppTheme.dark()`, which keep their current signatures.
  - A theme extension `LuyColors` (`coinKhr`, `coinUsd`, `ornament`, `receipt`, `ok`, `warn`, `over`) read with
    `context.luy` (an extension on `BuildContext`).

- [ ] **Step 1:** Write the tests:
  - for both brightnesses, `contrastRatio(scheme.onSurface, scheme.surface) >= 4.5`, `contrastRatio(onPrimary, primary) >= 4.5`,
    and `contrastRatio(luy.over, scheme.surface) >= 3`;
  - `theme.textTheme.bodyMedium!.height >= 1.5`;
  - the theme has a `LuyColors` extension.
- [ ] **Step 2:** Run `flutter test test/core/theme_test.dart`. Expected: FAIL (no `palette.dart`).
- [ ] **Step 3:** Implement. Build the `ColorScheme` from explicit colours (primary indigo, secondary saffron, tertiary lotus), not only from a
  seed. Add component themes: `NavigationBarTheme`, cards (24 px radius, no elevation, a tinted surface), `FilledButton` as
  a stadium shape, `InputDecoration` (filled, 16 px radius), and `AppBar` (transparent, left-aligned bold title).
- [ ] **Step 4:** Run the theme test and the full `flutter test`. Expected: PASS (78 + new).

### Task 2: Drawn shared widgets

**Files:**
- Create in `lib/core/ui/`: `kbach_painter.dart`, `ornament_header.dart`, `count_up_text.dart`, `money_coin.dart`,
  `progress_ring.dart`, `receipt_card.dart`, `empty_state.dart`, `lotus.dart`, `category_avatar.dart`
- Test: `test/core/ui_test.dart`

**Interfaces:**
- Consumes: `LuyPalette`, `context.luy`, `Money.format({khmerDigits})` from `lib/core/money/money.dart`.
- Produces:
  - `OrnamentHeader({required String title, String? subtitle, List<Widget> actions = const [], Widget? child})`: a sliver-free
    header with a kbach pattern at 8% opacity.
  - `CountUpText({required int minor, required String Function(int) format, TextStyle? style, Key? key})`: animates from 0, or
    shows the end value at once under reduce motion. The final text equals `format(minor)`.
  - `MoneyCoin({required Money money, required bool khmerDigits, required String label, Key? textKey})`: a circle with a rim and
    a `FittedBox` inside, so long amounts shrink. `textKey` goes on the amount `Text`.
  - `ProgressRing({required double value, required Widget center, double size = 72})`: draws `value.clamp(0, 1)`. The colour is
    ok below 0.8, warn from 0.8 to 1.0, and over above 1.0. Static helper: `ProgressRing.colorFor(double v, LuyColors c)`.
  - `ReceiptCard({required Widget child})`: a torn zig-zag top and bottom (`ReceiptClipper`), on the paper colour.
  - `StampMark({required String label})`: scales in from 1.6 to 1.0 and rotates -8°; static under reduce motion.
  - `EmptyState({required EmptyArt art, required String message, Widget? action})`, with
    `enum EmptyArt { wallet, receipt, chart, lotus, offline }`, each drawn by a small painter.
  - `Lotus({required double progress})`: 0 to 0.33 is a bud, up to 0.66 is half open, up to 1.0 is in full bloom. Static
    `Lotus.petalsFor(double p)` returns 2, 5 or 8.
  - `CategoryAvatar({required String? categoryKey})`: a coloured circle with an icon, using a fixed map from category key to
    (icon, colour), with a fallback.
- [ ] **Step 1:** Write the tests:
  - `CountUpText` shows `'១២,០០០ ៛'` after `pumpAndSettle`, and right after the first pump when `disableAnimations: true`;
  - `ProgressRing.colorFor`: 0.5 → ok, 0.85 → warn, 1.3 → over;
  - `Lotus.petalsFor`: 0 → 2, 0.5 → 5, 1 → 8;
  - `MoneyCoin` with 999,999,999 riel at 160 px width and textScaler 2.0 → `tester.takeException()` is null;
  - `EmptyState` renders the message for every `EmptyArt`.
- [ ] **Step 2:** Run it. Expected: FAIL.
- [ ] **Step 3:** Implement the widgets. Keep each painter under ~80 lines, with `shouldRepaint` comparing its inputs.
- [ ] **Step 4:** Run it. Expected: PASS.

### Task 3: Bottom-bar shell and More hub

**Files:**
- Create: `lib/app/shell.dart`, `lib/features/more/presentation/more_screen.dart`
- Modify: `lib/app/router.dart`, both `.arb` files (`navHome`, `more`), `integration_test/vertical_slice_test.dart` only if a
  finder changes
- Test: `test/app/shell_test.dart`

**Interfaces:**
- Produces:
  - `AppShell({required Widget child, required String location})`: a `NavigationBar` with Home, History, a centre mic,
    Insights and More.
  - The centre mic is a raised 64 px saffron circle with a soft glow. It carries `key: ValueKey('open-assistant')` and does
    `context.push('/assistant')`.
  - Routes: a `ShellRoute` holds `/`, `/transactions`, `/insights` and `/more`. All other routes are top-level, with
    `parentNavigatorKey: rootKey`.
  - Tabs use `context.go`.
- [ ] **Step 1:** Write the tests, using `LuyMateApp` with overrides as in `test/widget_test.dart`:
  - tapping the History tab shows the history screen;
  - tapping `open-assistant` shows `assistant-input`, and tapping the back tooltip returns to Home;
  - More lists Wallets, Budgets, Goals and Settings;
  - at textScaler 2.0 and 320×640, no exception is thrown.
- [ ] **Step 2:** Run it. Expected: FAIL.
- [ ] **Step 3:** Implement. Remove the Home chips' duplicate links only once More covers them.
- [ ] **Step 4:** Run `flutter test`. Expected: PASS, including `test/widget_test.dart`, unchanged.

### Task 4: Home

**Files:** Modify `lib/features/home/presentation/home_screen.dart`, and its tests if they need a finder change.

- An `OrnamentHeader` with the greeting and the settings icon.
- A hero row with two `MoneyCoin`s for today's spending. `textKey` is `today-KHR` / `today-USD`, and the amounts use `CountUpText`.
- A small status dot plus the API status text (`ដំណើរការ` stays findable).
- Quick actions: an "Add" pill and a receipt pill.
- The three latest transactions, using `CategoryAvatar` rows from the existing history provider. A "See all" link goes to `/transactions`.
- Errors use `EmptyState(art: offline)` with the existing retry.
- [ ] **Step 1:** Add a test: the 3 latest rows are shown, and at textScaler 2.0 and 320 px there is no overflow.
- [ ] **Step 2:** Implement.
- [ ] **Step 3:** Run `flutter test`. Expected: PASS.

### Task 5: Assistant

**Files:** Modify `assistant_screen.dart`, `voice_input_button.dart` (look only) and `audio_reply_button.dart`.

- User messages are right-aligned indigo bubbles; LuyMate messages are left-aligned surface bubbles with a small lotus avatar.
- The preview items sit inside a `ReceiptCard`, with dotted dividers and amounts in tabular figures. Confirming shows `StampMark(label: l10n.saved)`.
- While recording, an animated 5-bar waveform shows. Keep the `voice-recording` key.
- [ ] **Step 1:** Add a test: after confirm, `StampMark` is found; at textScaler 2.0 the receipt card doesn't overflow.
- [ ] **Step 2:** Implement. Keep every assistant key.
- [ ] **Step 3:** Run `flutter test`. Expected: PASS.

### Task 6: History, transaction form, category picker

**Files:** Modify `history_screen.dart`, `transaction_form_screen.dart` and `category_picker.dart`.

- History:
  - day headers are sticky-style pills ("ថ្ងៃនេះ" / "ម្សិលមិញ" / the date), with the totals on the right;
  - rows have a `CategoryAvatar`;
  - income is shown in jade with "+";
  - swiping shows a chili background with a bin icon;
  - an empty list shows `EmptyState(art: receipt)`.
- Form: a big amount field at the top, with a currency toggle as two coins, and categories as a grid of `CategoryAvatar` chips.
- [ ] **Step 1:** Add a test: an empty history shows the empty-state message.
- [ ] **Step 2:** Implement. Keep the `day-*`, `tx-*`, `form-*` and `category-food` keys.
- [ ] **Step 3:** Run `flutter test`. Expected: PASS.

### Task 7: Insights, Budgets, Goals

**Files:** Modify `insights_screen.dart`, `budgets_screen.dart` and `goals_screen.dart`.

- Insights: a donut with the category colours from `CategoryAvatar`'s map, the month total in its centre, and the comparison as up or down arrow chips.
- Budgets: each budget is a card with a `ProgressRing` and the remaining amount. Over budget, the card is tinted chili and shows a warning line.
- Goals: each goal is a card with a `Lotus(progress)` and a thin `LinearProgressIndicator` (still needed by the test). When complete, the lotus is in full bloom and a congratulation line shows.
- [ ] **Step 1:** Add tests: an over-budget card shows the over colour on the ring; a goal at 100% shows 8 petals.
- [ ] **Step 2:** Implement. Keep the `chart-*`, `compare-KHR` and `budget-status-*` keys.
- [ ] **Step 3:** Run `flutter test`. Expected: PASS.

### Task 8: Wallets and Settings

**Files:** Modify `wallets_screen.dart` and `settings_screen.dart`.

- Wallets: each wallet is a "card" (credit-card shape, indigo gradient, faint kbach, balance in large digits, currency badge).
- Settings: grouped sections with leading icons in tinted circles, and a language switch shown as two pills: ខ្មែរ / English.
- [ ] **Step 1:** Implement. Keep the `wallet-*` keys.
- [ ] **Step 2:** Run `flutter test`. Expected: PASS.

### Task 9: Verify

- [ ] `flutter analyze` reports "No issues found".
- [ ] `flutter test`: all pass.
- [ ] `scripts/e2e.sh` on the `luymate_pixel` emulator: PASS.
- [ ] Screenshots of all 10 screens in Khmer, in light and dark, saved to the scratchpad and shown to the user.
- [ ] A ui-ux-designer subagent reviews the screenshots and code for Khmer typography, contrast and touch targets. Fix
  confirmed findings, in at most 2 rounds.
- [ ] Update `docs/HANDOFF.md`. Ask the user before committing.

## Results (2026-12-20)
- All 9 tasks are done. `flutter analyze` is clean, `flutter test` passes 110 tests, and `scripts/e2e.sh` passes. 24 screenshots
  were checked.
- Deviations (rulings):
  - The form has no currency toggle, because the currency comes from the wallet.
  - Day headers have no "today" labels.
  - The budget ring colour follows the budget's own level, so exactly 100% counts as over.
  - The waveform uses implicit animation.
  - The `saved-N` key moved to the stamp, and `open-assistant` moved to the bar mic.
  - The donut centre total shows only with 2 or more categories.
- The final reviews found 8 important issues. All were fixed test-first: dark receipt contrast, clipped field labels, chat
  scrolling, Android back on tabs, overflows at 2x text, bar line height, and the Home error state.
