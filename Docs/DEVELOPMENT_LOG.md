# Development and Verification Log

## 2026-11-30 — Local build, automated tests, Simulator investigation, and workflow decision

### Environment

- Host: Mac mini M2, 8 GB RAM.
- Xcode: 27.2, Build 27B52.
- Simulator runtime: iOS 27.2.
- Simulator device: iPhone 17.
- Simulator UDID: `B0BF2A94-6362-4E5C-AF98-3E6DB4D83870`.
- App bundle identifier: `com.ouyangxinwei.dailyweeklyplanner`.

### Build and launch results

- Generic iOS Simulator build: **passed** (`BUILD SUCCEEDED`, exit code 0).
- iPhone 17 Simulator build: **passed**.
- App installation and launch through `xcrun simctl launch`: **successful**.
- Xcode emitted `Metadata extraction skipped, no AppIntents.framework dependency found`. This warning did not fail the build or test run.

### Automated test results

A single `xcodebuild test` invocation completed with `TEST SUCCEEDED` and exit code 0. The result bundle reported:

| Test | Result | Duration |
|---|---|---:|
| `TaskItemTests.testTaskItemInitializesWithPendingSyncState()` | Passed | 0.358 s |
| `DailyWeeklyPlannerUITests.testAppLaunches()` | Passed | 146.146 s |

The overall test command took approximately 816.851 seconds. Xcode used separate Simulator clones for the unit-test and UI-test runners.

**Coverage limitation:** the current UI test verifies app launch only. It does not test tab switching, adding tasks, completion toggling, deletion, or other interactive behavior. These two passing tests are not evidence that all user interactions work.

### Manual interaction issue observed

After the automated test command, `xcrun simctl list devices booted` showed no booted simulator. The iPhone 17 Simulator was booted again and Device Hub was opened.

The user manually observed:

- Planner launched, but switching between its two tabs did not work.
- Other buttons also appeared not to respond.
- The app log included `getpwuid_r did not find a match for uid 501` and UIKit `EventDispatch` messages, including many events with `shouldSend: 0`. These log lines alone do not establish the root cause.
- `Command + Shift + H` could return to the iPhone Home Screen.
- Tapping Settings and Safari initially appeared unresponsive.

### Simulator restart and follow-up observations

The following commands were executed successfully:

```bash
xcrun simctl shutdown B0BF2A94-6362-4E5C-AF98-3E6DB4D83870
xcrun simctl boot B0BF2A94-6362-4E5C-AF98-3E6DB4D83870
open -a /Applications/Xcode.app/Contents/Applications/DeviceHub.app
```

After restart:

- Tapping Safari caused a black screen initially; after approximately 30 seconds Safari displayed normally.
- When opening Settings, the user reported a delay of approximately 40 seconds and then an unexpected-termination alert for `MobileCal` (iOS Calendar-related process). The alert text was: `MobileCal が予期しない理由で終了しました。`
- The user later reported a screen transition worked, but was slow; subsequently the interface became unresponsive again.
- The user then ran `xcrun simctl shutdown` and confirmed `xcrun simctl list devices booted` showed no booted devices.

### Mac resource and process observations

- `memory_pressure` reported system-wide memory free percentage of 72%, with 0 throttled pages at the time of inspection. This is a point-in-time observation, not proof that no resource issue occurred earlier.
- Process inspection showed DeviceHub still running after the simulator device was shut down, with a reported CPU value of 26.8% in that sample. CoreSimulator helper processes were also present.
- The user requested a normal DeviceHub quit using `osascript -e 'tell application "DeviceHub" to quit'`. The command returned without an error. A post-quit process check was requested, but its result has not been supplied in this conversation.
- No force-kill, simulator erase, runtime deletion, or Xcode cache cleanup was performed.

### Assessment and unresolved cause

- The app can build, install, and launch.
- The two existing automated tests passed.
- Manual interaction in Planner was observed failing in the reported session.
- System-app startup/navigation was also slow, and a MobileCal crash alert appeared. This makes Simulator/Device Hub instability a reasonable investigation lead, but it does not prove the root cause.
- The exact cause remains **Undetermined / To Confirm**. Possible areas include Simulator input/rendering, app view hit-testing/overlays, main-thread work, or another runtime issue. No source-level diagnosis has been established.
- No Swift business/UI source code was changed as part of this investigation.

### User-approved development and testing policy (effective 2026-11-30)

The user explicitly chose to prioritize learning and feature development over repeated Simulator troubleshooting.

1. Simulator is **not** a prerequisite for routine development, code review, implementation, documentation, or GitHub progress.
2. At milestone acceptance points, deploy the app to the user's physical iPad and perform manual testing there.
3. Unit tests are run at meaningful logic milestones or when needed, not after every small change.
4. UI tests are considered after key user flows are implemented and stable enough to automate.
5. Build checks are performed at appropriate milestones; they are not a reason to block all work on Simulator.
6. The current Simulator issue remains **Undetermined / To Confirm** and is deferred unless a specific task requires Simulator automation or investigation.
7. The user is currently checking the physical iPad model and iPadOS version. Device details, signing team, and deployment setup are not yet confirmed.

### Physical iPad test device confirmed (user report, 2026-11-30)

- Device: iPad (10th generation).
- Model code: MPQ13J/A.
- OS: iPadOS 26.6.2.
- Apple technical specifications identify this generation as using the A14 Bionic chip and USB-C connector.
- This is the designated device for milestone manual acceptance testing.
- Xcode device recognition, Developer Mode status, signing team, and first installation remain **Undetermined / To Confirm**.

### Next actions

1. Continue feature work using the agreed analyze → propose → user approval for substantial implementation → update GitHub main → local sync/build at appropriate milestones workflow.
2. Connect the confirmed iPad (10th generation, MPQ13J/A, iPadOS 26.6.2) to the Mac and verify Xcode recognition.
3. Confirm Xcode signing team and configure the physical device for development deployment.
4. At the next suitable feature milestone, install the app on the iPad and manually verify the relevant user flows.
5. Revisit Simulator troubleshooting only if it becomes necessary for a concrete task.

### Testing cadence

- Routine development: code review and appropriate milestone Build; Simulator launch is optional.
- Unit tests: meaningful logic milestones, not every small change.
- UI tests: after key user flows are implemented and ready for automation.
- Manual acceptance: physical iPad.
- Never equate a launch-only UI test with complete interaction coverage.
