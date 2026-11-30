# Roadmap

## Product baseline and Web/iOS alignment

**Baseline date:** 2026-11-30  
**Web baseline repository:** [daily_weekly_planner](https://github.com/ouyangxinwei/daily_weekly_planner)  
**Baseline commit:** [95229d2ac576b78ac3a9e74e3d6858bf7eca963d](https://github.com/ouyangxinwei/daily_weekly_planner/commit/95229d2ac576b78ac3a9e74e3d6858bf7eca963d)

The current Web version at this baseline is the product reference for the iOS practice project. The near-term goal is to bring the iOS app's user-facing capabilities and behavior into reasonable alignment with this Web version.

- Use the Web product as it exists at the baseline above as the reference; do not redesign the iOS product independently without discussing the difference.
- If the Web project changes after this baseline, first assess whether the change is relevant to iOS and whether iOS should follow it. Keep the two clients aligned where practical.
- Do not preemptively redesign the iOS data layer for hypothetical future Web database changes.
- If a later Web revision changes database tables, columns, relationships, ownership, deletion semantics, or synchronization contracts, pause that specific integration decision and discuss the impact and migration/compatibility approach before changing iOS.
- Until such a change actually occurs, continue designing and implementing against the confirmed current Web behavior and data contract. Verify the live schema before implementing or changing remote data access; this baseline commit is a product/version reference, not a substitute for schema inspection.

## Phase 0 — Project skeleton and local environment verification

- [x] Create repository README and development documents.
- [x] Establish SwiftUI app, local model, and screen boundaries.
- [x] Add the Xcode project with app, unit-test, and UI-test targets.
- [x] Add local configuration example, optional local xcconfig include, and ignore rules.
- [x] Build on Mac mini with Xcode (Generic iOS Simulator and iPhone 17 Simulator).
- [x] Install and launch on an iOS Simulator.
- [x] Define a development-first workflow that does not depend on routine Simulator availability.
- [ ] Confirm stable manual interaction on the intended physical iPad (10th generation, MPQ13J/A, iPadOS 26.6.2).
- [x] Confirm physical test device: iPad (10th generation), model MPQ13J/A, iPadOS 26.6.2.
- [ ] Connect iPad, verify Xcode device recognition, configure signing, and install the app.

## Phase 1 — Web/Supabase contract discovery

- [ ] Inspect Web data usage and current Supabase schema against the product baseline.
- [ ] Document DTO fields, IDs, timestamps, user ownership, and deletion behavior.
- [ ] Review RLS and Realtime configuration.
- [ ] Agree on conflict/version semantics before coding sync.

## Phase 2 — Local task MVP

- [ ] Implement task create/edit/delete/complete flows.
- [ ] Add local repository and SwiftData migration tests.
- [ ] Add priority and due-date behavior after confirming product requirements.

## Phase 3 — Authentication and cloud access

- [ ] Add Supabase Swift SDK through SPM.
- [ ] Implement email/password authentication.
- [ ] Persist and restore session safely.
- [ ] Add remote task repository and error handling.

## Phase 4 — Offline sync

- [ ] Add durable sync queue and retry/backoff.
- [ ] Implement idempotent upload and server acknowledgements.
- [ ] Add Realtime subscription lifecycle.
- [ ] Implement and test conflict resolution.

## Phase 5 — Product polish

- [ ] Chinese, English, and Japanese localization.
- [ ] Accessibility and Human Interface Guidelines review.
- [ ] Expand unit/UI test coverage for completed business flows.
- [ ] Complete physical iPad acceptance checks for key user flows.
- [ ] TestFlight distribution.

## Deferred investigation

- [ ] iPhone 17 Simulator / Device Hub responsiveness issue — **Undetermined / To Confirm**. Do not block feature development; revisit only if Simulator automation or a specific task requires it.

## Later modules

Foreign language learning, development diary, organize, grades, future, memo, and company/business management are deferred until the core MVP is stable.
