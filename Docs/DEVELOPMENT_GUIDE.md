# Development Guide

## Environment

- macOS with a compatible Xcode installation
- Xcode project: `DailyWeeklyPlanner-iOS.xcodeproj`
- iOS deployment target: 17.0
- Swift Package Manager for external dependencies

Latest verified local environment (2026-11-30): Mac mini M2, 8 GB RAM; Xcode 27.2 (Build 27B52); iOS Simulator Runtime 27.2; iPhone 17 Simulator. Treat this as an observed environment, not a mandatory toolchain requirement.

## Configuration

1. Copy `Config/Config.example.xcconfig` to `Config/Config.xcconfig`.
2. The app target already uses `Config/Project.xcconfig`, which optionally includes the local file.
3. Fill in the Supabase project URL and public anon/publishable key when cloud integration is introduced.
4. Keep the local file untracked. Never embed a Supabase Service Role key in an iOS app.

## Workflow

- Develop directly on `main`; this practice project does not use routine feature or fix branches.
- Commit documentation, features, and fixes directly to `main`. Pull Requests are not part of the normal workflow.
- Keep each change small and reviewable. Use Conventional Commits, e.g. `feat: add task list screen`.
- Before substantial implementation, explain the approach, affected files, and risks, and wait for explicit user approval.
- Record incomplete work explicitly as 未完成 / Undetermined / To Confirm, including reason and next action.
- Update the relevant project documents as work progresses.

## Code conventions

- Follow Swift API Design Guidelines.
- Keep SwiftUI views focused on rendering and interaction.
- Put business orchestration in ViewModels/services, not in view bodies.
- Use Swift Concurrency for asynchronous work.
- Add tests for domain logic and persistence behavior.
- Keep comments useful and explain non-obvious decisions.

## Verification strategy

The default learning-oriented workflow is intentionally incremental; do not run every test suite after every small change.

- Routine development: build the changed target and manually exercise the changed behavior.
- Unit tests: run at meaningful logic milestones, especially for domain rules, persistence, data transformations, and synchronization.
- UI tests: run when a key user flow is implemented and stable enough to automate.
- Stage acceptance: combine manual checks with the relevant automated tests.
- Keep existing test targets and tests available for future coverage.
- Never mark a test as passed unless it was actually executed successfully. Distinguish test success from real-device/simulator interaction coverage.

## Verification checklist

- [x] Build the app target in Xcode / xcodebuild.
- [x] Run the app on an iOS Simulator at least once.
- [x] Run the current basic Unit Test and UI Test targets once.
- [ ] Verify normal manual interaction for tabs and task actions after resolving the current Simulator responsiveness issue.
- [ ] Verify project signing on the intended deployment device.
- [ ] Confirm no local secrets or personal data are staged before each commit.
- [x] Record actual results and unresolved issues.

## Current verified results (2026-11-30)

- Generic iOS Simulator build succeeded.
- iPhone 17 Simulator build succeeded.
- App installation and launch succeeded.
- One `TaskItemTests.testTaskItemInitializesWithPendingSyncState()` Unit Test passed.
- One `DailyWeeklyPlannerUITests.testAppLaunches()` UI Test passed.
- The full `xcodebuild test` command reported `TEST SUCCEEDED` (exit code 0).
- Manual interaction is **not yet verified**: a later manual session reported that Planner tabs and buttons did not respond. After Simulator shutdown/boot, Safari eventually displayed normally, but startup/navigation was slow and a MobileCal unexpected-termination alert appeared. See [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md).

## Current limitations

Supabase SDK integration, authentication, remote requests, sync, localization, and complete task CRUD remain 未完成. The current UI automation only checks app launch; it does not validate tab switching or task actions.
