# Data Sync Design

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
