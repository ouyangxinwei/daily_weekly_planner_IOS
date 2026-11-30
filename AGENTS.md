# AGENTS.md — Daily Weekly Planner iOS

## 1. Project Overview

This repository contains the native iOS client of Daily Weekly Planner.

- Platform: iOS
- Language: Swift
- UI: SwiftUI
- Local persistence: SwiftData
- Planned backend: Supabase
- Minimum iOS version: iOS 17.0

Read README.md and relevant files under Docs/ before making significant changes.

## 2. Architecture Rules

Follow Docs/ARCHITECTURE.md.

- Keep Views, ViewModels, Models, Persistence, Services, and Core responsibilities separated.
- Views must not directly access Supabase or issue network requests.
- ViewModels should coordinate UI state and application interactions.
- Use repository or service abstractions for data access.
- Keep local persistence independent from remote service implementation.
- Do not introduce unnecessary architectural complexity.

## 3. Data and Backend Rules

- Do not assume the final Web database schema without verification.
- Confirm shared database fields and API contracts with the Web project.
- Keep local models and remote DTOs appropriately separated when needed.
- Do not implement remote CRUD before confirming ownership, nullability, deletion, and RLS rules.
- Never place Supabase Service Role keys or other secrets in the iOS client.

## 4. Coding Standards

- Prefer clear, maintainable, and reusable Swift code.
- Avoid hard-coded business rules and environment-specific values.
- Use meaningful names.
- Handle errors explicitly.
- Avoid duplicated logic.
- Preserve existing project conventions unless there is a clear reason to change them.
- Support future extension without premature abstraction.

## 5. Configuration and Security

- Keep local configuration and secrets out of Git.
- Use the provided configuration examples as references.
- Never commit credentials, private keys, tokens, or personal configuration.
- Do not weaken security settings to bypass build or runtime errors.

## 6. Change Management

Before modifying files:

1. Inspect the relevant existing implementation.
2. Explain the intended changes and affected files.
3. Check related documentation and dependencies.
4. Avoid unrelated modifications.

After modifying files:

1. Review the complete diff.
2. Check for accidental changes and secrets.
3. Run relevant tests when possible.
4. Report commands executed and actual results.
5. Update documentation when architecture, behavior, or setup changes.

Do not commit, push, or delete files unless explicitly requested.

## 7. Testing

- Prefer small, focused changes.
- Add or update tests for meaningful business logic.
- Do not claim a build or test passed unless it was actually executed successfully.
- Clearly distinguish untested changes from verified changes.

## 8. Unconfirmed Decisions

When requirements are unclear:

- Record them as "Undetermined / To Confirm".
- Do not invent database fields, business rules, or API behavior.
- Continue with independent, confirmed work where possible.

## 9. Communication

Before substantial implementation, provide:

- Current situation
- Proposed approach
- Files expected to change
- Risks and unresolved decisions

After implementation, provide:

- Files changed
- Summary of changes
- Build and test results
- Remaining issues

## 10. User Approval

Before substantial implementation, wait for explicit user approval of the proposed approach.

Do not begin implementation merely because an issue or improvement has been identified.
