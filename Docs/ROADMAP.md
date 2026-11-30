# Roadmap

## Phase 0 — Project skeleton

- [x] Create repository README and development documents.
- [x] Establish SwiftUI app, local model, and screen boundaries.
- [x] Add the Xcode project with app, unit-test, and UI-test targets.
- [x] Add local configuration example, optional local xcconfig include, and ignore rules.
- [ ] Open and build on macOS with Xcode.
- [ ] Run on an iOS 17+ simulator.
- [ ] Verify project signing and bundle identifier.

## Phase 1 — Web/Supabase contract discovery

- [ ] Inspect Web `tasks` usage and current Supabase schema.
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
- [ ] Unit/UI test coverage and release configuration.
- [ ] TestFlight distribution.

## Later modules

Foreign language learning, development diary, organize, grades, future, memo, and company/business management are deferred until the core MVP is stable.
