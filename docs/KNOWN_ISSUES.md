# Known issues and technical debt

Confirmed problems only. Each item: impact → workaround → ticket.

| ID | Area | Issue | Impact | Ticket |
|---|---|---|---|---|
| KI-03 | API | Daily AI limits are count-then-call against D1; concurrent requests can overshoot a limit by a few calls. | Small cost overshoot under bursts. | LM-131 (Durable Object counter if needed) |
| KI-04 | API | Prototype auth: the client's random deviceId is the only credential, so anyone who copies it from a device can sign in as that user. Accounts do not survive losing the deviceId (reinstall). | Acceptable for the prototype only. | LM-014 |
| KI-05 | AI | Real Gemini behaviour is **not verified**: `responseJsonSchema` compatibility of the Zod-generated schema, Khmer audio accuracy and TTS output format have only been exercised with the mock provider. | First real run may need schema/prompt tweaks. | LM-052 |
| KI-06 | AI | Model prices in `src/ai/config/pricing.ts` are `null` until verified on Google's pricing page, so `est_cost_micro_usd` is NULL. | No cost estimate yet. | LM-052 |
| KI-07 | API | Compressed audio (m4a/aac/ogg/mp3) duration is estimated from file size, not decoded; only WAV duration is read from the header. The 4 MB cap still bounds cost. | A client can under-report duration within what its file size allows. | — |
| KI-10 | AI | Receipt amounts cannot be checked against user words (no text input); they rely on the confirmation step. Voice `amountText` is checked against the model's own transcript only. | Lower provenance guarantee for receipts/voice. | LM-051 (edit before confirm) |
| KI-11 | API | Auth trade-offs: two simultaneous re-registers of one device can leave two live sessions; an access token stays valid up to 1 h after its session is revoked (but not after account deletion). | Small window after sign-out/revoke. | LM-014 |
| KI-09 | CI | CI has never run on GitHub (no remote). The `dart format` gate is enabled and passes locally. | CI unverified. | LM-007 |
| KI-13 | Mobile | The offline cache and outbox (Drift/SQLite) are not encrypted on the device. They are wiped on account deletion. | Someone with access to an unlocked or rooted phone could read cached history. | Before beta |
| KI-14 | API | `/docs` and `/openapi.json` are public. | Reveals the API shape, no user data. Restrict by environment before production. | LM-141 |
| KI-15 | API | Receipt images are served only through the authenticated API; signed R2 URLs are not built (they need R2 S3 credentials). Retention defaults to 90 days. The app never sends `store=true`, so nothing is stored yet. | Feature incomplete; needs a policy decision. | LM-111 |
| KI-17 | API | The burst limiter uses fixed one-minute windows, so up to twice the limit can pass across a boundary, and each request costs one D1 write. | Acceptable for the prototype. | — |
| KI-18 | Mobile | iOS has never been built or run (Xcode incomplete, no CocoaPods); camera capture is tested only with a fake picker. | iOS and real camera behaviour unverified. | LM-142 |
| KI-19 | API | If the last R2 sweep fails during account deletion and the user never retries, a late-uploaded receipt image can be left behind (its row is gone, so the daily purge misses it). | Rare; add an R2 lifecycle rule on `receipts/` when a real bucket is created. | LM-111 |
