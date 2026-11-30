# Architecture

## Goals

- Keep the iOS client independent from the Web UI and implementation.
- Share the Supabase backend only through an agreed database/API contract.
- Keep UI, presentation state, persistence, and remote services separated.
- Make local-first behavior possible without coupling views to networking.

## Layers

| Layer | Responsibility |
|---|---|
| App | App entry point, dependency construction, environment |
| Views | SwiftUI screens and reusable visual components |
| ViewModels | Screen state and user interaction orchestration |
| Models | Local domain and persistence models |
| Persistence | SwiftData container and local repositories |
| Services | Authentication, Supabase access, synchronization |
| Core | Configuration, logging, extensions, shared utilities |

## Dependency direction

Views depend on ViewModels and domain-facing interfaces. ViewModels may depend on repository/service abstractions. Persistence and remote service implementations sit below those abstractions. Views must not issue Supabase requests directly.

## Current skeleton boundary

The initial model and screens are local scaffolding only. They do not assert the final Web `tasks` table schema. Confirm column names, types, nullability, user ownership, deletion behavior, and RLS with the Web project before implementing remote CRUD.

## Decisions to make later

- Supabase Swift SDK version and package integration.
- Authentication/session ownership and dependency injection.
- Exact Web database schema and DTO mapping.
- Local repository abstraction and migration policy.
- Sync queue, retry/backoff, idempotency, conflict resolution, and Realtime lifecycle.
- Localization resource strategy and supported locales.
