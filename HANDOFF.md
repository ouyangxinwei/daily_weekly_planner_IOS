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


## 6. Latest pause point — 2026-12-10 evening (read this first)

Stages 0–11 of the main repo roadmap (`docs/ios-development-roadmap-2026-12-10.md`) were implemented in one speed-first session. **Nothing has been built or tested yet.** The user chose this strategy: develop only; no Build, Unit Test, UI Test, Simulator or iPad deployment; no Supabase; commit directly to `main`.

### What exists now (code written, unverified)

- Stage 0 inventory: [Docs/PHASE0_INVENTORY.md](Docs/PHASE0_INVENTORY.md).
- Stage 1 domain/data ([Docs/PLANNER_DOMAIN_DESIGN.md](Docs/PLANNER_DOMAIN_DESIGN.md)): `PlanPeriod`, `PlannerCalendar` (Web-compatible period keys, Monday weeks), `PlannerError`; `TaskItem` gained optional period/category/priority/dueAt/archivedAt/referenceURL fields (lightweight migration); new `PlanCompletion` model keyed `planId|period|periodKey`; `PlannerRepository` + `SwiftDataPlannerRepository`.
- Stage 2: `PlannerViewModel`; rewritten `PlannerHomeView` with Today / Week / Month / Year, Unscheduled section for legacy records, `PlanEditorSheet` (create/edit), `PlanRowView`, `PlanDetailView`; iPad regular width uses `NavigationSplitView`, compact falls back to one column.
- Stage 3: swipe/context actions for edit, archive, delete (confirmation; cascades completion records); `MoreView` + `ArchivedPlansView` (restore / permanent delete). No trash in v1.
- Stage 4: category management (`PlannerCategory`, More → Categories), Web sort modes + category filter + search (`PlanListOptions`), ★ priority, overdue `dueAt`, local reminders (`ReminderScheduler`) with permission states. Field contract: [Docs/FIELD_CONTRACT.md](Docs/FIELD_CONTRACT.md).
- Stage 5: tabs Tasks / Modules / More (`@SceneStorage`, iOS 18 `.sidebarAdaptable`), shared UI in `Views/Components/CommonUI.swift` (error alert, delete confirmation, success toast, empty state, chips, submit button). See [Docs/NAVIGATION_AND_UI.md](Docs/NAVIGATION_AND_UI.md).
- Stage 6: six workspace modules (work, language tasks, organize, results, future, memo) sharing the Web plan shape — `WorkspaceModule`, `ModuleItem` / `ModuleCategory`, `ModuleRepository`, `ModuleViewModel`, `ModuleWorkspaceView`; generic `CategoryManagerView`. Scope and not-doing list: [Docs/WORKSPACE_MODULES.md](Docs/WORKSPACE_MODULES.md).
- Stage 7: language-learning workspace mirroring Web V2.1.0 (home, content, TOEIC bank, practice, review, records, notes, Web-compatible JSON import/export) — `StudyDomain`, `StudyItem`/`StudyRecord`/`StudyNote`, `StudyRepository`, `LanguageStudyViewModel`, `Views/LanguageLearning/`. See [Docs/LANGUAGE_LEARNING.md](Docs/LANGUAGE_LEARNING.md).
- Stage 8: module item detail page, memo source tag, global search across plans and the six modules (Modules tab search bar). Results metrics / future milestones / memo pinning do not exist on Web and are parked. See [Docs/PERSONAL_MODULES.md](Docs/PERSONAL_MODULES.md).
- Stage 9: development diary (local on iOS; Web keeps it in Supabase) with week/day views, weekly review and search; AI tools manager with Web-compatible JSON merge import/export. See [Docs/AUXILIARY_MODULES.md](Docs/AUXILIARY_MODULES.md).
- Stage 10: More → Settings (language, appearance, launch tab), full JSON backup compatible with the Web full export plus an `ios` extension, import preview with merge / replace per section, local data clearing. See [Docs/SETTINGS_AND_BACKUP.md](Docs/SETTINGS_AND_BACKUP.md).
- Stage 11: String Catalog `Resources/Localizable.xcstrings` (465 keys, en / zh-Hans / ja), runtime messages and domain names localized through `LocalizedStringKey`, VoiceOver announcements, reduce-motion and haptics in shared feedback. On first build, open the catalog in Xcode and merge any keys whose interpolation type was guessed wrong. See [Docs/LOCALIZATION_AND_ACCESSIBILITY.md](Docs/LOCALIZATION_AND_ACCESSIBILITY.md).
- Random plans are never deleted on iOS (Web deletes expired ones); they are filtered by the selected period.

### Next task — first verification pass on the Mac mini

1. `git pull --ff-only origin main`, open `DailyWeeklyPlanner-iOS.xcodeproj`.
2. Build. Expect to fix compile errors: the `project.pbxproj` entries (Domain, Repositories, Archive, Categories, Modules, LanguageLearning, Auxiliary, Settings groups; 40 new app files + 7 test files) and new SwiftUI code were written by hand without Xcode.
3. Run Unit Tests: `TaskItemTests`, `PlannerCalendarTests`, `PlannerListTests`, `ModuleRepositoryTests`, `StudyWorkspaceTests`, `GlobalSearchTests`, `AuxiliaryModuleTests`, `BackupServiceTests` (all written, none run). The UI test asserts `navigationBars["Planner"]` (changed in stage 5, not yet run).
4. Check SwiftData lightweight migration on a store that already has old `TaskItem` rows (iPad).
5. Check reminder permission prompt and a scheduled notification on the iPad.
6. Import a Web language-workspace backup JSON on the iPad and check the TOEIC pages.
7. Export a full backup from Settings, import it back (merge and replace), and import a Web full export.
8. Open `Resources/Localizable.xcstrings` in Xcode, merge keys whose `%@` / `%lld` type was guessed wrong, then check the app in Chinese, English and Japanese, with the largest text size, VoiceOver and dark mode.
9. Only then continue with roadmap stage 12.

### Remaining work after this pause (status at end of 2026-12-10)

| Item | Status |
|---|---|
| Roadmap stages 1–11 (about 85–105 subtasks) | Code written, **not built or tested** |
| First Build / test fix pass (steps above) | Not started — the next task |
| Stage 12 Supabase auth and remote data (10 subtasks) | Not started; deferred. Needs the real Schema / RLS / RPC first; Web `planner_login` returns only a Boolean (no session/token) |
| Stage 13 offline sync, conflicts, Realtime, release (13 subtasks) | Not started; deferred |

Parked pending a product decision (not scheduled in any stage):

- Learning meetings module (Web `src/learning-meetings`).
- Trash / recycle bin (v1 has archive only).
- Results score trends, future-goal milestones, memo pinning (not in Web).
- Whether local-only diary entries are uploaded once stage 12 connects the cloud.
- Company / repository / stock / agent / weather features: not planned for iOS.

### Verification boundary at this pause

- Build / Unit Test / UI Test / Simulator / iPad: **not executed** (postponed per the current strategy).
