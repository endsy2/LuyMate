# Architecture overview

Short map of the system. Details: `architecture/SYSTEM_DESIGN.md`, `architecture/DATABASE_DESIGN.md`,
`api/API_CONTRACTS.md`, `ai/architecture.md`.

```
Flutter app (apps/mobile)                      Cloudflare Worker (apps/api)
 features/<f>/presentation  ─┐                  Hono app (src/app.ts)
 features/<f>/application   ─┼─ Dio (JWT) ──►    ├─ /health
 features/<f>/data          ─┘                   ├─ /api/v1/assistant/* ─► src/ai (provider-independent)
 core/{theme,money,network}                      │                          ├─ providers: gemini | mock
 Drift (offline cache, later)                    │                          ├─ services: intent, speech, usage, receipt
                                                 │                          └─ tools: summary, expenses, prepare draft
                                                 ├─ modules/{transactions,wallets,...} ─► Drizzle ─► D1 (SQLite)
                                                 └─ R2 binding RECEIPTS (receipt images, only with consent)
```

## Key rules
- **Modular monolith**, feature folders. A module folder exists only when it has code (see
  `apps/api/src/modules/`).
- **AI boundary**: the model only classifies and extracts into a Zod-validated schema. All arithmetic, data access,
  wallet resolution and reply text are backend code. Writes need a draft + explicit confirm.
- **Money/time**: integer minor units + currency; UTC ms + Asia/Phnom_Penh `local_date`.
- **Config**: validated once per isolate (`src/env.ts`); secrets only in `.dev.vars` / Wrangler secrets.
- **Mobile**: feature-first with data/application/presentation; Riverpod for DI and state; gen-l10n (km default).
