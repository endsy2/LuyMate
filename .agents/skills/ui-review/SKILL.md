---
name: ui-review
description: Review a LuyMate screen or flow for Khmer-first usability, accessibility and finance clarity, producing concrete fixes. Use before merging UI changes or when a screen feels confusing.
---

# ui-review

## Purpose
Catch UX problems that tests do not.

## Activation criteria
New or changed screen, usability complaint, Khmer text clipping.

## Required context
Screen code, screenshots (Khmer and English), relevant ARB strings, ticket acceptance criteria.

## Workflow
1. Check each state: loading, empty, error, offline, success.
2. Khmer: font renders (no tofu), line height ≥ 1.5, no truncation of stacked glyphs, natural wording.
3. Finance clarity: currency always visible; USD and KHR never merged; preview before saving; destructive actions confirmed.
4. Accessibility: touch targets ≥ 48dp, contrast ≥ 4.5:1, semantic labels for icons, text scales to 200%.
5. Report findings by severity with a concrete fix each.

## Project constraints
Recommendations only; implementation goes to flutter-engineer.

## Verification
Every finding has screen, problem, user impact and fix.

## Deliverables
Findings list (blocker/major/minor) and approval or rejection.
