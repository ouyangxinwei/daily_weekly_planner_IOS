# Handoff — Daily Weekly Planner iOS

**Last updated:** 2026-12-10  
**Repository:** https://github.com/ouyangxinwei/daily_weekly_planner_IOS  
**Branch:** main

This file is the restart point for the next development session. Read it before making changes.

## 1. First read on resumption

Read these files in order:

1. README.md — project overview and current product baseline.
2. AGENTS.md — collaboration, architecture, safety, and approval rules.
3. HANDOFF.md — this restart note.
4. Docs/ROADMAP.md — current milestones and remaining work.
5. Docs/DEVELOPMENT_GUIDE.md — local environment and verification workflow.
6. Docs/DEVELOPMENT_LOG.md — actual build/test/device history.
7. Docs/COMMANDS_AND_TROUBLESHOOTING.md — commands and known environment issues.

## 2. Current confirmed state

### Repository and workflow
- Repository: ouyangxinwei/daily_weekly_planner_IOS
- Work directly on main; this learning project does not use routine feature branches or pull requests.
- The user has authorized direct GitHub main updates.
- Explain significant implementation changes and obtain explicit user approval before coding them.
- Keep the user informed of exact changed files, commit IDs, verification performed, and remaining issues.
- Do not use Codex for development.
- Development-first: Simulator availability is not a prerequisite. Do not repeatedly troubleshoot Simulator unless a concrete task requires it.
- At milestone acceptance points, deploy to the user's physical iPad for manual testing.
- Unit Tests are run at meaningful logic milestones or when needed; UI Tests after key flows are implemented and stable. Do not run every suite after every small change.
- Distinguish code review, Build, Unit Test, UI Test, Simulator behavior, and physical-device manual testing accurately.

### Local development environment
- Host: Mac mini M2, 8 GB RAM.
- Xcode: 27.2 (Build 27B52).
- Project: DailyWeeklyPlanner-iOS.xcodeproj
- Scheme / app target: DailyWeeklyPlanner
- Bundle Identifier: com.ouyangxinwei.dailyweeklyplanner
- Minimum deployment target: iOS 17.0.
- App architecture: Swift + SwiftUI + SwiftData; Supabase integration is planned, not yet complete.

### Physical iPad — deployment succeeded
- Device: iPad (10th generation), model code MPQ13J/A.
- OS: iPadOS 26.6.2.
- Xcode device label: Innovative Solutions IncのiPad.
- Device UDID: 00008101-001155EE1E87001E.
- Xcode Devices and Simulators showed device as Available.
- A data-capable USB-C cable was required; replacing the initial cable resolved the connection issue.
- User accepted “Trust This Computer” on the iPad.
- Apple Account login in Xcode → Settings → Apple Accounts succeeded.
- Signing was configured in TARGETS → DailyWeeklyPlanner → Signing & Capabilities using a Development Team, Xcode Managed Profile, and Apple Development certificate.
- First launch was blocked because the Developer App certificate was not trusted. User trusted it in iPad Settings → General → VPN & Device Management.
- Planner then successfully opened on the physical iPad. User explicitly reported that it was not laggy during use.
- This confirms installation and launch, plus the user's initial smoothness observation. It does not confirm every task workflow or all tab interactions.

### Non-blocking screen-sharing limitation
Xcode displayed:
“Screen Sharing Unavailable — ... must be running iOS 27.0 or above to screen share with this Mac.”

The iPad is on iPadOS 26.6.2. This is a screen-sharing feature limitation only; it did not prevent device recognition, installation, or launch. Do not recommend upgrading iPadOS merely to remove this screen-sharing message.

## 3. Next work — recommended order

1. Resume by checking the local Git working tree before syncing; preserve any uncommitted work.
2. Pull the latest origin/main after confirming the local state.
3. Review the two Xcode interface configuration Issues that appeared during the first physical-device run:
   - “All interface orientations must be supported unless the app requires full screen.”
   - “A launch configuration or launch storyboard or xib must be provided unless the app requires full screen.”
4. Inspect project settings and current app configuration, then propose the smallest correct fix. Do not set “Requires Full Screen” merely to silence the messages. Obtain user approval before significant implementation/configuration changes.
5. Continue the MVP feature work after resolving or explicitly deferring those issues. The app skeleton and unified SwiftUI login screen are committed. Current default is a development-only login bypass: any input, including empty fields, proceeds to Planner without credential verification or Supabase access. The existing Web planner_login RPC implementation is retained behind an authentication interface for later activation. Supabase/cloud database connection is intentionally deferred while local Planner features are developed. Complete task CRUD, offline sync, Realtime, app-wide localization, and full interaction tests remain incomplete.
6. At the next feature milestone, deploy to the physical iPad and manually verify the relevant user flow.

## 4. Simulator status

- iPhone 17 Simulator (iOS 27.2) previously built, installed, and launched the app.
- One Unit Test and one launch-only UI Test passed in a previous xcodebuild test run.
- Later Simulator manual interaction was unresponsive/slow; system apps were also slow and MobileCal showed an unexpected-termination alert.
- Root cause remains Undetermined / To Confirm.
- The user chose to defer Simulator investigation. It must not block normal development.
- The previous UI Test only checked app launch; it did not test tabs or task actions.

## 5. Immediate local resume commands

Open Terminal and go to the project:

    cd ~/Projects/daily_weekly_planner_IOS
    git status --short --branch

Inspect the output before pulling. If there are local changes, do not overwrite or discard them; review and preserve them first. If the working tree is clean, sync:

    git pull origin main

Open the project:

    open DailyWeeklyPlanner-iOS.xcodeproj

To confirm the connected physical device when needed:

    xcrun xctrace list devices

Expected physical-device entry includes:
Innovative Solutions IncのiPad (26.6.2) (00008101-001155EE1E87001E)

No need to open Simulator for routine development.

## 6. Open questions / to confirm

- Inspect and resolve the two Xcode interface configuration Issues listed above.
- Confirm whether the iPad Developer Mode remains On if Xcode later requests it; user believes it is currently On based on prior development use.
- Perform real-device manual acceptance for tab switching and task create/complete/delete when those flows are ready.
- Supabase schema, authentication, RLS, sync conflict policy, and remote API contract remain to be confirmed before implementing cloud data access.
- Simulator / Device Hub root cause remains deferred and undetermined.

## 7. Documentation updated on 2026-11-30

The latest physical-device deployment outcome is recorded in:
- README.md
- Docs/DEVELOPMENT_GUIDE.md
- Docs/ROADMAP.md
- Docs/DEVELOPMENT_LOG.md
- Docs/COMMANDS_AND_TROUBLESHOOTING.md
- This new HANDOFF.md

See Docs/DEVELOPMENT_LOG.md for the detailed chronological record.


## 8. Documentation and learning workflow

- Start at Docs/README.md for the documentation map and Web/iOS ownership boundaries.
- Follow Docs/DEVELOPMENT_WORKFLOW.md for the feature loop: analyze → explain proposal → obtain approval for substantial implementation → implement in small steps → explain code → verify → document → commit.
- Follow Docs/LEARNING_GUIDE.md for progressive Swift / SwiftUI / Xcode explanations. The user learns through actual project work; a separate full Swift course is not a prerequisite.
- Use Docs/templates/FEATURE_RECORD_TEMPLATE.md for substantial feature work. Small changes can be summarized in Docs/DEVELOPMENT_LOG.md.
- Keep long-term rules in the relevant guide, chronological facts in DEVELOPMENT_LOG.md, and unfinished work in ROADMAP.md or the relevant topic document.
- Mark unverified items clearly. Never present planned work or unrun tests as completed.


## 9. Login implementation status (2026-12-04)

### Confirmed backend contract
- The original Web app calls POST /rest/v1/rpc/planner_login.
- JSON parameters: p_username, p_password.
- The function returns Boolean and does not issue a JWT or session token.
- The username is used directly; no username-to-email mapping is involved.
- The current checked-in SQL restricts accepted username to oooo. This is repository evidence; the live database still needs to be tested.
- The user chose to use the existing Web account oooo for the first iOS version and not modify the Web backend.

### Code now committed
- DailyWeeklyPlanner/Views/LoginView.swift
- DailyWeeklyPlanner/ViewModels/LoginViewModel.swift
- DailyWeeklyPlanner/Services/PlannerAuthenticationService.swift
- DailyWeeklyPlanner/App/DailyWeeklyPlannerApp.swift
- DailyWeeklyPlanner-iOS.xcodeproj/project.pbxproj
- Related status updates in README, LOGIN_DESIGN, ROADMAP, and DEVELOPMENT_LOG.

### Important session behavior
- The RPC returns only true/false. iOS currently keeps the signed-in flag in memory only.
- A full app restart returns to the login page; the user must sign in again.
- Password is not saved to UserDefaults or SwiftData and is cleared after the request.
- Do not claim persistent login or a durable server session.
- No Web code, database schema, or SQL function was changed.

### Next steps on Mac mini
1. Sync the latest main after checking git status.
2. No Supabase Config/Config.xcconfig is required for the current local development login mode.
3. Open Xcode and build the DailyWeeklyPlanner scheme.
4. Verify that Sign In proceeds to Planner without credentials or network access.
5. Deploy to the physical iPad at a suitable milestone for manual acceptance.
6. When cloud integration is resumed, configure Supabase locally, switch the default service to PlannerAuthenticationService, restore validation, and verify the live backend before enabling remote data.


## 10. Current login mode update (2026-12-04)

- User decision: keep the login UI but temporarily allow entry without credential verification so local feature development can proceed.
- `DevelopmentAuthenticationService` is the default; it accepts empty or arbitrary username/password input and makes no network request.
- `PlannerAuthenticating` preserves the service interface; `PlannerAuthenticationService` and the existing RPC implementation remain available but inactive.
- Do not configure Supabase now. Cloud database access, RLS/user scoping, secure session/token, and sync are later work.
- This bypass is development-only and must be replaced before production release.
- Local Build and device acceptance of this latest change are pending.


## 11. Planner main page status (updated 2026-12-10)

### Confirmed latest status (2026-12-10)
- The user confirmed the Planner home design baseline. The formal specification is `Docs/PLANNER_HOME_DESIGN.md`.
- Decisions: Today is the default landing view; weeks run Monday–Sunday; iPad uses adaptive two-column layout when wide enough; iPhone/narrow windows use one column; plan time is optional; v1 includes archive but no trash/recovery.
- Uncertain details are listed in the design document's “保留 / 待确认事项” section. Do not block independent UI work on these details; revisit each before implementing the affected behavior.
- The current default remains `DevelopmentAuthenticationService`: empty or arbitrary credentials enter Planner without network access or credential verification.
- Supabase/cloud database configuration and integration remain intentionally deferred.
- The first home-shell step is implemented: Today / Week switching, day/week navigation, return-to-today, and Monday–Sunday date selection. Today is now connected to existing SwiftData TaskItem records. Existing/new records without date assignment appear in an explicit Unscheduled section; create (title + optional notes) and completion persist locally. No schema migration or Supabase access was added. Week content remains a placeholder pending Web period/cycle-to-local-date mapping. Next: confirm that mapping, implement scheduled-date assignment and Week content, then editing, archive, and adaptive iPad layout.

### Next action when resuming
1. Read the restart documents in Section 1, especially this file, `Docs/ROADMAP.md`, and the latest `Docs/DEVELOPMENT_LOG.md` entry.
2. On the Mac mini, run `cd ~/Projects/daily_weekly_planner_IOS` and `git status --short --branch`. Preserve any local changes.
3. If the working tree is clean, run `git pull origin main`; then open `DailyWeeklyPlanner-iOS.xcodeproj`.
4. Read `Docs/PLANNER_HOME_DESIGN.md` and inspect `MainTabView.swift`, `TaskListView.swift`, `TaskViewModel.swift`, `TaskItem.swift`, and the SwiftData app configuration.
5. Continue from the latest Today local-data implementation. First confirm Web period / cycleId semantics and the local scheduled-date mapping; do not treat dueAt as the plan date. Then implement date assignment and Week content. Explain any new schema/migration impact before expanding the model.
6. At an appropriate milestone, manually verify the feature on the physical iPad. Simulator troubleshooting is not a prerequisite.

### Suggested message to restart the work
“继续 daily_weekly_planner_IOS。请先阅读 GitHub main 中最新的 HANDOFF.md、ROADMAP.md 和 DEVELOPMENT_LOG.md。Today 已接入 SwiftData，未安排日期的记录可新增和完成；下一步核对 Web period / cycleId 规则，设计本地计划日期映射，再实现日期计划和 Week 内容。不要接入 Supabase。”

### Verification boundary
- Confirmed by the user: latest development login successfully enters and displays the Planner page in Simulator.
- This confirms the login-to-Planner navigation in that run. The subsequent local Today implementation now adds SwiftData-backed plan creation (title + optional notes) and completion, but its new XCTest cases have not yet been run and the flow has not yet been accepted on the physical iPad.
- Editing, archive, date assignment, Week content, category management, cloud access, and the remaining interactions are not yet complete.
- Do not claim that the latest changes were independently built or tested on the assistant's side.


## 12. Planner home shell implemented — 2026-12-10

- The Tasks tab now opens PlannerHomeView.
- Today / Week switching, previous/next day and week navigation, return-to-today, and Monday–Sunday date selection are implemented as UI state.
- Today reads existing SwiftData TaskItem records; title/optional notes creation and completion are persisted locally. Records without a date remain explicitly Unscheduled. No schema migration was introduced.
- More tab, login, and development authentication remain unchanged.
- Xcode Build, automated tests, and physical iPad acceptance have not yet been run for this change.

### Next development sequence
1. Confirm Web period / cycleId semantics and design a local scheduled-date mapping without confusing dueAt (deadline) with the plan date.
2. Implement date assignment and connect selected-day / Week content to scheduled records.
3. Add editing and the minimal archive flow.
4. Implement adaptive iPad wide two-column / narrow single-column layout.
5. Run Xcode Build and Unit Tests, then manually accept the Today create/complete flow on the physical iPad.


### 13. Today local data connection (2026-12-10)

- PlannerHomeView reads real TaskItem records from SwiftData.
- Records without date assignment are shown under **Unscheduled** and are explicitly not treated as belonging to the selected day.
- Users can create a local plan with a required title and optional notes; the record is persisted immediately.
- Tapping a plan toggles completion; the ViewModel updates updatedAt, preserves the pending sync marker, and saves.
- No new model fields or SwiftData migration were introduced.
- The Week view remains an explicit placeholder until Web period/cycle semantics are mapped to local date assignment.
- Added in-memory SwiftData tests for create, validation, notes, and completion. These tests are added but not yet run in Xcode.
- Supabase, cloud CRUD, and sync remain deferred.


## 6. Latest pause point — 2026-12-10 (read this first)

### Confirmed product rule

The user explicitly selected **Option A: keep iOS behavior aligned with the Web planner**.

- A plan belongs to a period type, not one fixed creation date.
- Ordinary daily / weekly / monthly / yearly plans appear in every period of their type.
- Random daily / weekly / monthly plans are temporary and appear only in the cycle identified by their `cycleId`.
- Completion is period-specific: the same daily plan can be completed independently on different dates; the same weekly plan can be completed independently in different weeks.
- Week starts Monday.
- Today uses the selected calendar date's daily period; Week uses the selected date's Monday-based weekly period.
- `dueAt` is a reminder/deadline only. It does not assign a plan to a day or week. Do not infer ownership from `createdAt` or `updatedAt`, either.
- The Web reference logic was checked in `src/planner/planner-domain.js`; the full product rule is recorded in [Docs/PLANNER_HOME_DESIGN.md](Docs/PLANNER_HOME_DESIGN.md), section 12.

### Current iOS implementation boundary

- `PlannerHomeView.swift` is the Tasks tab landing page with Today / Week navigation.
- Today is connected to the existing SwiftData `TaskItem` records. Existing records are explicitly shown as **Unscheduled** because the current model has no period ownership.
- Creating a plan currently saves title and optional notes locally, without a date/time assignment.
- Completion currently toggles the single `TaskItem.isCompleted` value. It is **not yet period-specific** and must be redesigned before claiming Web-equivalent completion behavior.
- Week content is still a placeholder.
- No period fields, separate completion-record model, or SwiftData migration has been implemented.
- Supabase authentication/data/sync remains deferred; development login bypass is still the active default.

### Next task — design only, no coding yet

1. Review the Web period semantics and current iOS `TaskItem` / `TaskViewModel` / SwiftData container.
2. Propose the smallest local representation for completion keyed by plan ID + period + period key, including how existing unscheduled TaskItem records are handled.
3. Explain expected file/model changes, migration and compatibility risks, and tests.
4. Present the proposal and wait for the user's explicit approval before changing SwiftData or Swift code.

After approval, implement daily and weekly period filtering and period-specific completion. Then complete Week content, edit/archive flows, and adaptive iPad layout in sensible small steps.

### How to resume on the Mac mini

The repository is `ouyangxinwei/daily_weekly_planner_IOS`, branch `main`.

1. Open Terminal and run:

       cd ~/Projects/daily_weekly_planner_IOS
       git status --short --branch

2. If the working tree is clean, synchronize:

       git pull --ff-only origin main

   If it is not clean, do not discard or overwrite local work. Inspect `git diff` and `git status` first, preserve or commit the work as appropriate, then sync.

3. Open the Xcode project:

       open DailyWeeklyPlanner-iOS.xcodeproj

4. For the next ChatGPT / developer session, start with:

   > 继续开发慢慢计划 iOS 版。先阅读仓库 HANDOFF.md、AGENTS.md、Docs/PLANNER_HOME_DESIGN.md 和 Docs/ROADMAP.md。今天已确认 iOS 与 Web 版采用相同的 period / cycleId / periodKey 规则。先检查当前代码并提出最小化的本地周期完成状态设计，说明旧 TaskItem 如何兼容；先给我方案，等我确认后再改 SwiftData 或代码。不要接入 Supabase，也不要把 dueAt 当作计划日期。

### Verification boundary at this pause

- Today's work is product-rule confirmation and documentation only; no Swift source, Xcode project, SwiftData schema, or Supabase code was changed.
- No Xcode Build / Unit Test / UI Test or physical iPad acceptance was run today.
- The XCTest cases added during the earlier Today local-data work remain unexecuted in Xcode.
- This is a documentation / design checkpoint, not a claim that correct period ownership or period-specific completion has been implemented.
