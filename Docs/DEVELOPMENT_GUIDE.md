# Development Guide

## Environment

- macOS with a compatible Xcode installation
- Xcode project: `DailyWeeklyPlanner-iOS.xcodeproj`
- iOS deployment target: 17.0
- Swift Package Manager for external dependencies

Latest observed local environment (2026-11-30): Mac mini M2, 8 GB RAM; Xcode 27.2 (Build 27B52); iOS Simulator Runtime 27.2; iPhone 17 Simulator. Treat this as an observed environment, not a mandatory toolchain requirement.

Physical acceptance-test device confirmed by the user: iPad (10th generation), model code MPQ13J/A, running iPadOS 26.6.2. Apple lists the 10th-generation iPad with A14 Bionic and USB-C. USB connection, Xcode device recognition, Development Team signing, managed profile, certificate trust, installation, and first launch were verified on 2026-11-30. Full business-flow acceptance remains outstanding.

## Configuration

1. Copy `Config/Config.example.xcconfig` to `Config/Config.xcconfig`.
2. The app target already uses `Config/Project.xcconfig`, which optionally includes the local file.
3. Fill in the Supabase project URL and public anon/publishable key when cloud integration is introduced.
4. Keep the local file untracked. Never embed a Supabase Service Role key in an iOS app.

## Documentation and learning workflow

- Start with [Docs/README.md](README.md) for the document map.
- Follow [DEVELOPMENT_WORKFLOW.md](DEVELOPMENT_WORKFLOW.md) for the feature-development loop.
- Follow [LEARNING_GUIDE.md](LEARNING_GUIDE.md) for progressive Swift / SwiftUI / Xcode explanations.
- Use [templates/FEATURE_RECORD_TEMPLATE.md](templates/FEATURE_RECORD_TEMPLATE.md) for substantial feature work; concise changes can be recorded in DEVELOPMENT_LOG.md.
- The user does not need to finish a separate Swift course before implementation. Explain key code, concepts, and Xcode operations as they arise in the real project.

## Workflow

- Develop directly on `main`; this practice project does not use routine feature or fix branches.
- Commit documentation, features, and fixes directly to `main`. Pull Requests are not part of the normal workflow.
- Keep each change small and reviewable. Use Conventional Commits, e.g. `feat: add task list screen`.
- Before substantial implementation, explain the approach, affected files, and risks, and wait for explicit user approval.
- Record incomplete work explicitly as 未完成 / Undetermined / To Confirm, including reason and next action.
- Update the relevant project documents as work progresses.
- The development process must not depend on the iOS Simulator being available. Continue confirmed work through code review, implementation, documentation, and GitHub synchronization.

## Code conventions

- Follow Swift API Design Guidelines.
- Keep SwiftUI views focused on rendering and interaction.
- Put business orchestration in ViewModels/services, not in view bodies.
- Use Swift Concurrency for asynchronous work.
- Add tests for domain logic and persistence behavior.
- Keep comments useful and explain non-obvious decisions.

## Verification strategy

The default learning-oriented workflow is intentionally incremental; do not run every test suite after every small change.

- Routine development: review the changed code and build at an appropriate milestone. A Simulator launch is not a prerequisite.
- Physical-device manual testing: deploy to the user's iPad for milestone acceptance after its model/iPadOS details, signing, and deployment setup are confirmed.
- Unit tests: run at meaningful logic milestones, especially for domain rules, persistence, data transformations, and synchronization.
- UI tests: run when a key user flow is implemented and stable enough to automate. Simulator-based UI tests are optional and must not block routine development.
- Stage acceptance: combine iPad manual checks with relevant automated tests where useful.
- Keep existing test targets and tests available for future coverage.
- Never mark a test as passed unless it was actually executed successfully. Distinguish build success, automated test success, Simulator behavior, and physical iPad interaction coverage.

## Verification checklist

- [x] Build the app target in Xcode / xcodebuild.
- [x] Run the app on an iOS Simulator at least once during initial project setup.
- [x] Run the current basic Unit Test and UI Test targets once.
- [x] Confirm physical iPad connection, installation, and initial launch; full task-flow interaction acceptance remains pending.
- [x] Confirm iPad model and iPadOS version: iPad (10th generation), MPQ13J/A, iPadOS 26.6.2.
- [x] Confirm the device family is compatible with the app's iOS 17.0 deployment target.
- [x] Verify Xcode recognizes the iPad and confirm signing / first installation.
- [x] Verify Xcode signing and install the app on the intended iPad.
- [ ] Confirm no local secrets or personal data are staged before each commit.
- [x] Record actual results and unresolved issues.

## Current verified results (2026-11-30)

- Generic iOS Simulator build succeeded.
- iPhone 17 Simulator build succeeded.
- App installation and launch succeeded.
- One `TaskItemTests.testTaskItemInitializesWithPendingSyncState()` Unit Test passed.
- One `DailyWeeklyPlannerUITests.testAppLaunches()` UI Test passed.
- The full `xcodebuild test` command reported `TEST SUCCEEDED` (exit code 0).
- The current UI automation only checks app launch; it does not validate tab switching or task actions.
- Manual interaction in the Simulator was observed failing/slow during a later session. The Simulator was shut down and Device Hub was asked to quit. The underlying cause is unconfirmed; see [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md) and [COMMANDS_AND_TROUBLESHOOTING.md](COMMANDS_AND_TROUBLESHOOTING.md).
- The user has chosen to defer routine Simulator troubleshooting and use the physical iPad for manual acceptance testing.

## Current limitations

Supabase SDK integration, authentication, remote requests, sync, localization, and complete task CRUD remain 未完成. The physical iPad (10th generation, MPQ13J/A, iPadOS 26.6.2) has been recognized by Xcode and the app has been signed, installed, and launched. Full business-flow acceptance remains pending. The current UI automation only checks app launch.


## 实体 iPad 部署结果更新（2026-11-30）

本节为上方较早的设备识别/签名待确认记录的最新状态，以下结果优先：

- [x] 使用支持数据传输的 USB-C 线连接 Mac mini；更换线缆后设备正常显示。
- [x] Finder 识别 iPad，用户在 iPad 上确认“信任此电脑”。
- [x] xcrun xctrace list devices 显示实体设备：Innovative Solutions IncのiPad (26.6.2) (00008101-001155EE1E87001E)。
- [x] Xcode Devices and Simulators 显示 iPad (10th generation) / 26.6.2 / Available。
- [x] Xcode Apple Accounts 登录成功；项目 Signing & Capabilities 已配置 Development Team、Xcode Managed Profile 和 Apple Development 证书。
- [x] 首次运行因开发者证书未受信任而被 iPadOS 拒绝；用户在 Settings → General → VPN & Device Management 中信任证书。
- [x] Planner 已成功安装并在实体 iPad 上打开；用户反馈操作不卡顿。

### 仍待处理

- Xcode 屏幕共享提示 iPadOS 27.0+，因此当前 iPadOS 26.6.2 无法使用该屏幕共享功能；不影响本次安装与启动。
- Xcode 曾显示两项界面配置 Issue：需要支持所有界面方向（除非要求全屏），以及需要提供 Launch Screen 配置（除非要求全屏）。尚未检查/修复。
- 尚未对任务新增、完成、删除、Tab 切换等完整业务流程进行系统性实机验收。
- Bundle Identifier 已确认：com.ouyangxinwei.dailyweeklyplanner。Signing Team 的显示名称和证书细节应以本机 Xcode 为准；不要把私密账号信息写入公共文档。

后续阶段性手动验收继续使用实体 iPad；不要求屏幕共享可用，也不恢复 Simulator 作为开发前置条件。
