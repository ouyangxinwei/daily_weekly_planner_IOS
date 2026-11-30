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
3. Run relevant builds/tests when appropriate and possible.
4. Report commands executed and actual results.
5. Update documentation when architecture, behavior, or setup changes.

The user has explicitly authorized direct updates to GitHub main for this project. Significant implementation changes still require an explanation of the plan and explicit user approval before implementation.

## 7. Development and Verification Strategy

The project follows a learning-oriented, development-first workflow. Simulator availability is not a prerequisite for routine development.

- Continue design, code review, implementation, documentation, and GitHub updates even when Simulator is unavailable.
- Build at appropriate milestones; do not require a build or simulator launch after every small documentation or code change.
- Deploy to the user's physical iPad for milestone manual acceptance once device details, signing, and deployment setup are confirmed.
- Unit tests: run at meaningful logic milestones or when needed, not after every small change.
- UI tests: run after key user flows are implemented and stable enough to automate.
- Simulator: optional diagnostic/test environment only. Do not spend routine development time repeatedly troubleshooting it.
- If Simulator becomes unstable, record evidence and unresolved questions in Docs/DEVELOPMENT_LOG.md and Docs/COMMANDS_AND_TROUBLESHOOTING.md, then defer investigation unless it blocks a required task.
- Never mark a test as passed unless it was actually executed successfully. Clearly distinguish build success, automated test success, and physical-device manual verification.

### Learning-oriented development

Follow [Docs/DEVELOPMENT_WORKFLOW.md](Docs/DEVELOPMENT_WORKFLOW.md) and [Docs/LEARNING_GUIDE.md](Docs/LEARNING_GUIDE.md). The user does not need to complete a separate Swift course before feature development. Explain key files, technical choices, data flow, and relevant new concepts in the context of actual changes. When Mac / Xcode actions are required, provide concrete menu paths or commands and explain expected results.

## 8. Unconfirmed Decisions

When requirements are unclear:

- Record them as "Undetermined / To Confirm".
- Do not invent database fields, business rules, API behavior, device compatibility, or signing configuration.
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
