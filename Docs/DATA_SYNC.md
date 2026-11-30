# Data Sync Design

## Product baseline and change policy

The iOS app follows the current Web product as its initial functional reference:

- Baseline date: **2026-11-30**
- Web repository: [daily_weekly_planner](https://github.com/ouyangxinwei/daily_weekly_planner)
- Baseline commit: [95229d2ac576b78ac3a9e74e3d6858bf7eca963d](https://github.com/ouyangxinwei/daily_weekly_planner/commit/95229d2ac576b78ac3a9e74e3d6858bf7eca963d)

The immediate objective is to keep the iOS and Web versions aligned in user-facing features and behavior as far as practical. This is a product-alignment rule; it does not mean that the iOS implementation must copy the Web UI or internal code structure.

Do not make speculative database or synchronization redesigns in anticipation of possible future Web changes. When a later Web revision actually changes the database or its contract, assess that concrete change and discuss its impact, compatibility, and migration plan before modifying the iOS data layer. Until then, use the confirmed current Web contract. Inspect the actual schema and RLS policies before implementing remote access; the baseline commit identifies the product snapshot but does not document every database detail.

## Target

Offline-first local persistence with asynchronous cloud synchronization and Realtime notifications.

## Intended flow

1. User action is persisted locally first.
2. A durable sync queue records create/update/delete intent.
3. Sync worker sends idempotent changes to Supabase.
4. Server acknowledgements update local sync metadata.
5. Realtime events notify this client about remote changes.
6. Incoming changes are reconciled without overwriting local unsynced edits.

## Required contract decisions

Before implementing sync, inspect the actual Web repository and Supabase project:

- Table and column names, SQL types, defaults, nullability.
- Primary key strategy and whether IDs are generated client-side.
- `user_id` ownership and RLS policies.
- Timestamp source and timezone representation.
- Version/revision field or another optimistic concurrency mechanism.
- Delete semantics (hard delete, soft delete, tombstone).
- Conflict policy and tie-breaking rules.
- Realtime publication/table configuration.
- Retry behavior, idempotency, and duplicate delivery handling.

## Conflict handling

Last Write Wins is a proposed policy, not yet approved or implemented. Client device clocks are not a safe sole authority. Prefer a server-controlled revision or a documented version/timestamp contract. Preserve local pending changes until the server confirms their outcome.

## Security

- Use only the public anon/publishable key in the client.
- Enforce user-level access through Supabase RLS.
- Never ship a Service Role key in the app.
- Treat Realtime payloads as untrusted input and validate ownership and model state.

## Status

未完成：No Supabase requests, Realtime subscriptions, retry queue, or conflict resolver are implemented in this skeleton.
