# Project context (stable)

Changes rarely. Current status lives in `HANDOFF.md`; plans in `ROADMAP.md`.

## Goal
LuyMate (working name) is a Khmer-first AI personal finance assistant for Cambodia. People record income and
expenses, manage wallets, budgets and savings by typing, speaking or photographing receipts, in Khmer, English
or a mix of both. First milestone: a Khmer voice command becomes a confirmed, saved expense with a spoken
Khmer confirmation (see `ROADMAP.md`, Milestone 1).

## Users
Cambodian smartphone users (Android first) who handle both US dollars and Cambodian riel daily — often in the
same day, from cash and bank apps (ABA, ACLEDA, Wing). Many prefer speaking Khmer to typing it.

## Domain facts
- Two currencies in daily use: USD (minor unit = cent) and KHR (minor unit = riel; no smaller unit in practice).
- Prices are spoken with Khmer number words (ម៉ឺន = 10,000, សែន = 100,000, លាន = 1,000,000) and Khmer digits (០-៩).
- Code-switching is normal: "ម្សិលមិញ Grab 3 dollars".
- Time zone: Asia/Phnom_Penh (UTC+7, no daylight saving).

## Principles
1. Cheap to run: free tiers, Flash-Lite models, mock AI by default, strict limits.
2. Never wrong about money: integer minor units, no cross-currency sums, AI output never trusted, user confirms writes.
3. Khmer first: Khmer UI by default, Khmer replies and speech, Khmer test data.
4. Simple: modular monolith on Cloudflare Workers + D1; Flutter app; no extra infrastructure.

## Stack (summary)
API: Hono, TypeScript strict, Cloudflare Workers, Drizzle + D1, R2 (reserved), Zod, JWT, OpenAPI/Swagger, @google/genai.
Mobile: Flutter, Riverpod, GoRouter, Dio, Freezed, Drift, secure storage, fl_chart, record, just_audio, image_picker.
AI: `gemini-3.5-flash-lite` (understanding, audio input, structured output), `gemini-3.8-flash-lite-tts` (Khmer speech).

## Constraints
No microservices, Kubernetes, Redis, queues, paid infrastructure, production deployment or real financial data
during the prototype. No real Gemini calls in automated tests.
