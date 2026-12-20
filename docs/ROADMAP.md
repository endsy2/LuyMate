# Roadmap and MVP backlog

Status source of truth: the ticket folders (`tickets/<status>/`). This file is the overview; regenerate the tables
when tickets change. Priorities: **P0** = needed for Milestone 1 or a hard prerequisite, **P1** = MVP, **P2** = after MVP.
Sizes: S ≤ 1 day, M ≤ 3 days, L > 3 days (agent-assisted estimates).

## Already built (do not duplicate)
- **LM-001** monorepo foundation, **LM-002** AI dev environment, **LM-003** AI layer: assistant chat/voice/tts/confirm/receipt
  endpoints, drafts + idempotent confirm, Khmer money parser, limits, usage tracking, 40-case dataset. See `tickets/done/`.

## Milestone 1 — vertical slice (product validation)
Record Khmer voice → API → Gemini extraction → preview → confirm → save in D1 → updated daily spending → Khmer spoken
confirmation. Exit criteria: LM-140 passes locally, LM-130 review PASS, LM-052 baseline recorded.

```mermaid
flowchart LR
  LM004[LM-004] --> LM005[LM-005]
  LM004[LM-004] --> LM006[LM-006]
  LM010[LM-010] --> LM011[LM-011]
  LM006[LM-006] --> LM011[LM-011]
  LM010[LM-010] --> LM020[LM-020]
  LM006[LM-006] --> LM050[LM-050]
  LM011[LM-011] --> LM050[LM-050]
  LM020[LM-020] --> LM050[LM-050]
  LM050[LM-050] --> LM060[LM-060]
  LM050[LM-050] --> LM071[LM-071]
  LM070[LM-070] --> LM071[LM-071]
  LM080[LM-080] --> LM081[LM-081]
  LM011[LM-011] --> LM081[LM-081]
  LM010[LM-010] --> LM130[LM-130]
  LM060[LM-060] --> LM130[LM-130]
  LM070[LM-070] --> LM130[LM-130]
  LM080[LM-080] --> LM130[LM-130]
  LM060[LM-060] --> LM140[LM-140]
  LM071[LM-071] --> LM140[LM-140]
  LM081[LM-081] --> LM140[LM-140]
  LM130[LM-130] --> LM140[LM-140]
```

### Recommended implementation order
| Wave | Tickets (parallel within a wave, max 3 agents, no shared files) | Why |
|---|---|---|
| 1 | **LM-004** (mobile, flutter-engineer) · **LM-010** (API auth, backend-engineer) · **LM-080** (API analytics) | Unblocks everything; disjoint files |
| 1b | **LM-070** (API confirm audio) · **LM-052** (real eval — needs your approval for paid calls) | Independent of wave 1 files (LM-070 touches assistant routes only) |
| 2 | **LM-005** (font) · **LM-006** (API client) · **LM-020** (default wallets, after LM-010) | Foundations for screens |
| 3 | **LM-011** (mobile auth) → **LM-050** (assistant screen) | Sequential: same feature area |
| 4 | **LM-060** (voice) · **LM-071** (playback) · **LM-081** (home totals) | Different feature folders; integrate via providers |
| 5 | **LM-130** (security review) → **LM-140** (E2E) | Milestone gate |

Use one git worktree per parallel ticket and an integrator pass (`docs/AI_WORKFLOW.md`).

## Milestone 2 — MVP (P1)
Manual entry and history (LM-030/031/032), wallets and categories (LM-021/022/040/041), edit before confirm (LM-051),
clarification turns (LM-053), voice polish and audio eval (LM-061/062), charts (LM-082), budgets (LM-090/091), receipts UI
(LM-110), offline cache (LM-120), hardening and privacy (LM-131/132), staging, Android build and pilot (LM-141/142/143), CI on GitHub (LM-007).

Parallel tracks after Milestone 1: **API track** (LM-030 → LM-090 → LM-091), **mobile track** (LM-022, LM-031/032 after APIs),
**AI track** (LM-053, LM-062), **ops track** (LM-007, LM-141, LM-142).

## Milestone 3 — after MVP (P2)
Transfers (LM-033), update/delete by voice (LM-054), comparison view (LM-083), budget UI (LM-092), savings (LM-100/101),
receipt storage and eval (LM-111/112), offline outbox (LM-121), locale sync (LM-013), production auth (LM-014), voice settings (LM-072).

## Open product decisions
- Production authentication method (LM-014).
- Receipt image storage and retention policy (LM-111).
- Approval and budget for real Gemini calls during development (LM-052, LM-062, LM-112).

## Full backlog

### EPIC 01 — Project Foundation

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-001 | Monorepo foundation (API + mobile shell + CI) | P0 | L | done | — | architect, backend-engineer, devops-engineer |
| LM-002 | AI development environment (Claude Code + Codex) | P0 | M | done | — | architect, devops-engineer |
| LM-003 | Provider-independent AI layer (chat, voice, TTS, confirm, receipt) | P0 | L | done | LM-001 | ai-engineer, backend-engineer, security-reviewer |
| LM-004 | Install Flutter, generate native folders, make mobile checks green | P0 | S | review | — | flutter-engineer, devops-engineer |
| LM-005 | Bundle Noto Sans Khmer and verify Khmer typography | P0 | S | done | LM-004 | ui-ux-designer, flutter-engineer |
| LM-006 | Mobile API client foundation and error model | P0 | M | done | LM-004 | flutter-engineer |
| LM-007 | Enable dart format gate and first GitHub CI run | P1 | S | review | LM-004 | devops-engineer |

### EPIC 02 — Authentication and User Profile

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-010 | Device registration auth with access and refresh tokens | P0 | M | done | — | backend-engineer, database-engineer, security-reviewer |
| LM-011 | Mobile auth bootstrap and secure token storage | P0 | S | done | LM-010, LM-006 | flutter-engineer |
| LM-012 | User profile API (GET/PATCH /users/me) | P1 | S | done | LM-010 | backend-engineer |
| LM-013 | Persist language choice and sync with profile | P2 | S | done | LM-012, LM-011 | flutter-engineer |
| LM-014 | Decide and implement production authentication | P2 | L | backlog | LM-010 | architect, security-reviewer, backend-engineer |

### EPIC 03 — Wallet Management

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-020 | Default wallets on registration | P0 | S | done | LM-010 | backend-engineer |
| LM-021 | Wallet CRUD API with balances | P1 | M | done | LM-010 | backend-engineer, database-engineer |
| LM-022 | Wallet list and create screens | P1 | M | done | LM-021, LM-011 | ui-ux-designer, flutter-engineer |

### EPIC 04 — Transaction Management

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-030 | Transactions CRUD API with idempotent create | P1 | M | done | LM-010 | backend-engineer, database-engineer |
| LM-031 | Manual transaction entry screen | P1 | M | done | LM-030, LM-041 | ui-ux-designer, flutter-engineer |
| LM-032 | Transaction history screen | P1 | M | done | LM-030, LM-011 | flutter-engineer |
| LM-033 | Transfers between own wallets | P2 | M | done | LM-030, LM-021 | database-engineer, backend-engineer, ai-engineer |

### EPIC 05 — Category Management

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-040 | Categories API (system + custom) | P1 | S | done | LM-010 | backend-engineer |
| LM-041 | Category picker with Khmer names | P1 | S | done | LM-040 | flutter-engineer |

### EPIC 06 — AI Assistant and Intent Recognition

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-050 | Assistant screen: text request, preview card, confirm | P0 | M | done | LM-006, LM-011, LM-020 | ui-ux-designer, flutter-engineer, qa-engineer |
| LM-051 | Edit preview items before confirming | P1 | M | done | LM-050 | backend-engineer, flutter-engineer |
| LM-052 | Baseline real Gemini evaluation (opt-in, paid) | P0 | S | ready | — | ai-engineer |
| LM-053 | Clarification follow-up turns | P1 | M | done | LM-050 | ai-engineer, backend-engineer |
| LM-054 | Update and delete transactions via assistant | P2 | M | done | LM-030, LM-050 | ai-engineer, backend-engineer |

### EPIC 07 — Khmer Voice Input

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-060 | Record Khmer voice command and send to /assistant/voice | P0 | M | done | LM-050 | flutter-engineer, qa-engineer |
| LM-061 | Voice UX states and errors | P1 | S | done | LM-060 | ui-ux-designer, flutter-engineer |
| LM-062 | Voice accuracy evaluation with fictional recordings | P1 | M | backlog | LM-052, LM-060 | ai-engineer, qa-engineer |

### EPIC 08 — Khmer Text-to-Speech

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-070 | Spoken Khmer confirmation after saving | P0 | S | done | — | backend-engineer, ai-engineer |
| LM-071 | Play TTS audio in the app with mute toggle | P0 | S | done | LM-050, LM-070 | flutter-engineer |
| LM-072 | Voice settings and Khmer pronunciation review | P2 | S | backlog | LM-071, LM-052 | ui-ux-designer, ai-engineer |

### EPIC 09 — Dashboard and Analytics

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-080 | Daily spending summary API | P0 | S | done | — | backend-engineer |
| LM-081 | Home dashboard: today's spending per currency | P0 | S | done | LM-080, LM-011 | flutter-engineer |
| LM-082 | Monthly category breakdown chart | P1 | M | done | LM-080 | backend-engineer, flutter-engineer |
| LM-083 | Spending comparison view | P2 | M | done | LM-082 | backend-engineer, flutter-engineer |

### EPIC 10 — Budget Management

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-090 | Budgets schema and API | P1 | M | done | LM-030, LM-040 | database-engineer, backend-engineer |
| LM-091 | Budget status in the assistant | P1 | S | done | LM-090 | ai-engineer |
| LM-092 | Budget screens and alerts | P2 | M | done | LM-090 | ui-ux-designer, flutter-engineer |

### EPIC 11 — Savings Goals

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-100 | Savings goals schema and API | P2 | M | done | LM-021 | database-engineer, backend-engineer |
| LM-101 | Savings goals UI | P2 | M | done | LM-100 | flutter-engineer |

### EPIC 12 — Receipt Scanning

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-110 | Receipt capture UI | P1 | M | done | LM-050 | flutter-engineer |
| LM-111 | Receipt storage with consent and retention | P2 | M | review | LM-110 | security-reviewer, backend-engineer |
| LM-112 | Receipt extraction evaluation | P2 | S | backlog | LM-052, LM-110 | ai-engineer |

### EPIC 13 — Offline Support

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-120 | Drift local cache for wallets and transactions | P1 | L | done | LM-032, LM-022 | flutter-engineer, database-engineer |
| LM-121 | Offline manual entry outbox with idempotent sync | P2 | L | done | LM-120, LM-030 | flutter-engineer, backend-engineer |

### EPIC 14 — Security and Privacy

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-130 | Security review of the vertical slice | P0 | S | review | LM-010, LM-060, LM-070, LM-080 | security-reviewer, code-reviewer |
| LM-131 | Burst rate limiting, duration verification and CORS policy | P1 | S | done | — | backend-engineer, security-reviewer |
| LM-132 | Data export and account deletion | P1 | M | done | LM-010 | backend-engineer, security-reviewer |

### EPIC 15 — Testing and Release

| Ticket | Title | P | Size | Status | Depends on | Agents |
|---|---|---|---|---|---|---|
| LM-140 | Vertical slice end-to-end test | P0 | M | done | LM-060, LM-071, LM-081, LM-130 | qa-engineer |
| LM-141 | Staging environment on Cloudflare free tier | P1 | M | backlog | LM-130 | devops-engineer |
| LM-142 | Android internal test build | P1 | M | backlog | LM-004, LM-141 | devops-engineer, flutter-engineer |
| LM-143 | Khmer pilot usability test | P1 | S | backlog | LM-140, LM-142 | ui-ux-designer, qa-engineer |
