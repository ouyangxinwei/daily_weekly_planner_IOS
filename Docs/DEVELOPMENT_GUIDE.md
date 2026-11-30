# Development Guide

## Environment

- macOS 14+
- Xcode 15+
- iOS deployment target 17.0
- Swift Package Manager for external dependencies

The project must be opened with `DailyWeeklyPlanner-iOS.xcodeproj`. Verify the selected Xcode version and simulator runtime locally.

## Configuration

1. Copy `Config/Config.example.xcconfig` to `Config/Config.xcconfig`.
2. The app target already uses `Config/Project.xcconfig`, which optionally includes the local file.
3. Fill in the Supabase project URL and public anon/publishable key when cloud integration is introduced.
4. Keep the local file untracked. Never embed a Supabase Service Role key in an iOS app.

## Workflow

- Develop directly on `main`; this practice project does not use routine feature or fix branches.
- Commit documentation, features, and fixes directly to `main`. Pull Requests are not part of the normal workflow.
- Keep each change small and reviewable. Use Conventional Commits, e.g. `feat: add task list screen`.
- Prefer small changes with a clear test/verification result.
- Record incomplete work explicitly as 未完成, including reason and next action.

## Code conventions

- Follow Swift API Design Guidelines.
- Keep SwiftUI views focused on rendering and interaction.
- Put business orchestration in ViewModels/services, not in view bodies.
- Use Swift Concurrency for asynchronous work.
- Add tests for domain logic and persistence behavior.
- Keep comments useful and explain non-obvious decisions.

## Verification checklist

- [ ] Build the app target in Xcode.
- [ ] Run unit tests.
- [ ] Run UI tests when the corresponding flow exists.
- [ ] Verify at least one iOS 17+ simulator.
- [ ] Confirm no local secrets or personal data are staged.
- [ ] Record actual results; do not report unrun checks as passed.

## Current limitations

The repository skeleton has not yet been built on a macOS/Xcode host. Supabase SDK integration, authentication, remote requests, sync, localization, and production-grade tests remain 未完成.
