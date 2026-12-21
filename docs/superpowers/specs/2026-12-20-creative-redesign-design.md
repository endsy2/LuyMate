# LuyMate creative redesign (approved 2026-12-20)

## Intent
Make every screen of the mobile app feel distinct, warm and worth opening daily. The app should stop looking like a default
Material template before the pilot with Khmer users (LM-143). This is a visual and interaction change only: behaviour, data and
API stay as they are.

## Goals
- A recognisable LuyMate identity drawn from modern Khmer textiles: deep indigo, saffron gold and a lotus-pink accent, with
  a faint Khmer ornament (kbach) behind screen headers, in light and dark mode.
- Voice first: a big glowing mic at the centre of a bottom bar, so the assistant is always one tap away.
- Each screen gets one memorable element:
  - Home: today's spending as two "coins", riel and dollar, with count-up numbers.
  - Assistant: chat bubbles and a paper-receipt preview with torn edges, plus a stamp when a draft is confirmed.
  - History: grouped by day, with coloured category icons.
  - Budgets: green, amber and red progress rings.
  - Goals: a lotus that blooms as the goal fills.
  - Empty and error states: drawn illustrations instead of plain text.

## Non-goals
- No new features, endpoints or data.
- No new packages and no image assets: everything is drawn in code with CustomPainter, built-in animations and `fl_chart`,
  which the app already uses.
- No change to copy meaning. New strings exist in both Khmer and English.

## Anti-goals (a failure even if it works)
- Clipped Khmer script: keep a line height of at least 1.5 on Khmer text and never fix text heights.
- USD and KHR added together or shown as one total.
- Lost accessibility: contrast below WCAG AA, touch targets under 48 px, or animations that ignore "reduce motion".
- Broken tests: existing keys (`open-assistant`, `voice-start`, `confirm-1`, `today-USD`…), Khmer texts, tooltips (ថយក្រោយ)
  and the settings icon on Home keep working.

## Approaches
1. **Theme only** (colours and component themes). Cheap, but every screen keeps the same template shape. Rejected: it is not
   "more creative".
2. **New design system plus a per-screen restyle, with a bottom-bar shell.** Chosen by the user.
3. **Full rewrite with a third-party UI kit.** Rejected: it adds dependencies and risks Khmer typography and the tests.

## Decided how
- Tokens and theme live in `lib/core/theme/`: `app_theme.dart` (expanded), `palette.dart`, and `ornament.dart`
  (a kbach CustomPainter).
- Shared widgets live in `lib/core/ui/`: `ornament_header`, `money_coin`, `count_up_text`, `progress_ring`, `receipt_card`
  (torn-edge clipper), `empty_state` (drawn illustrations), `lotus` (goal bloom) and `category_avatar`.
- Navigation: a GoRouter `ShellRoute` with a bottom bar for Home `/`, History `/transactions`, Insights `/insights` and a new
  More `/more` hub (Wallets, Budgets, Goals, Settings). The centre mic pushes `/assistant`. Other screens push over the shell.
- Motion respects `MediaQuery.disableAnimations`.

## Left to the builder
Exact colour values (checked for AA contrast), ornament geometry, animation curves and durations, and the layout details
of each screen.
