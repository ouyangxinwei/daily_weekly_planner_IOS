# Commands and Troubleshooting Knowledge Base

本文件集中记录 Daily Weekly Planner iOS 项目在 Mac mini / Xcode 开发过程中实际使用过的命令、用途、结果解释和安全注意事项。优先复用已验证的命令；不要为了排查而随意执行清理、删除或强制终止操作。

## 1. 当前开发与测试原则

- 日常开发不依赖 iOS Simulator；Simulator 不是设计、代码修改、文档更新或 GitHub 推进的前置条件。
- 阶段性手动验收使用用户的实体 iPad。
- Unit Test 在重要业务逻辑阶段或有必要时执行。
- UI Test 在关键用户流程完成并适合自动化后执行。
- Simulator 故障记录为 Undetermined / To Confirm，除非某项工作明确需要它，否则暂缓排查。
- 已确认阶段性实机设备：iPad（第 10 世代），型号代码 MPQ13J/A，iPadOS 26.6.2；Xcode 识别、签名团队和首次部署设置仍待确认。

## 2. Simulator 设备状态

### 列出当前已启动的模拟器

```bash
xcrun simctl list devices booted
```

用途：查看当前处于 Booted 状态的模拟器。

判断：
- 列出 iPhone/iPad 和 UDID：设备处于启动状态。
- 只有平台标题、没有设备：当前没有 Booted 设备。
- 该命令只查询状态，不启动或关闭设备。

### 列出可用设备

```bash
xcrun simctl list devices available
```

用途：查看当前 Xcode 可用的模拟器设备及 Runtime。

### 启动指定模拟器

```bash
xcrun simctl boot <DEVICE_UDID>
```

用途：启动指定设备。将尖括号占位符替换为实际 UDID，不要原样输入。

### 正常关闭指定模拟器

```bash
xcrun simctl shutdown <DEVICE_UDID>
```

用途：正常关闭指定模拟器。不会删除该模拟器，也不会清除其中安装的 App 或数据。

### 启动已安装的 App

```bash
xcrun simctl launch <DEVICE_UDID> <BUNDLE_IDENTIFIER>
```

本项目曾使用：
```bash
xcrun simctl launch B0BF2A94-6362-4E5C-AF98-3E6DB4D83870 com.ouyangxinwei.dailyweeklyplanner
```

用途：在指定模拟器上启动已安装的应用。若设备未启动或 App 未安装，命令会返回错误。

## 3. 打开 Xcode 27.2 的 Device Hub

本次环境中，Xcode 27.2 的设备管理界面通过 Device Hub 打开；不要假设存在独立的 `Simulator.app`。

```bash
open -a /Applications/Xcode.app/Contents/Applications/DeviceHub.app
```

用途：打开 Device Hub 界面，以查看和操作模拟器设备。

注意：打开 Device Hub 不等于模拟器设备已启动。可用 `xcrun simctl list devices booted` 单独确认设备状态。

## 4. 查看 App 日志

本项目曾使用以下命令查看最近 5 分钟、进程名为 DailyWeeklyPlanner 的日志：

```bash
xcrun simctl spawn <DEVICE_UDID> log show --last 5m --style compact --predicate 'process == "DailyWeeklyPlanner"' | tail -60
```

本次使用的完整示例：

```bash
xcrun simctl spawn B0BF2A94-6362-4E5C-AF98-3E6DB4D83870 log show --last 5m --style compact --predicate 'process == "DailyWeeklyPlanner"' | tail -60
```

说明：
- `--last 5m`：查询最近 5 分钟。
- `--style compact`：使用紧凑日志格式。
- `--predicate`：筛选指定进程。
- `tail -60`：只显示最后 60 行，避免输出过长。

解释日志时不要只凭单条信息判断根因。例如本次出现的 `getpwuid_r did not find a match for uid 501` 和 UIKit `EventDispatch` / `shouldSend: 0` 行，单独都不足以证明触摸事件为何没有响应。

## 5. 检查 Mac 内存状态

```bash
memory_pressure
```

用途：查看 macOS 当前内存压力相关统计。

重点观察：
- `System-wide memory free percentage`：命令执行时系统报告的空闲内存比例。
- `Pages throttled`：是否有内存节流页面。
- Compressor / Swap I/O：压缩内存和交换活动的统计。

注意：
- 这是执行时的状态快照。
- Swapins / Swapouts 等计数可能是累计值，不能单独据此判断当前内存压力。
- 不要仅凭一次输出就建议关闭系统服务、清理缓存或重启整台 Mac。

本次记录：空闲内存比例为 72%，Pages throttled 为 0。该结果只代表检查当时的状态。

## 6. 检查 Simulator / Device Hub 相关进程

```bash
ps aux | grep -E 'Simulator|CoreSimulator|DeviceHub' | grep -v grep
```

用途：查看名称中包含 Simulator、CoreSimulator 或 DeviceHub 的进程。

输出常见列：
- USER：运行进程的用户。
- PID：进程编号。
- %CPU：采样时 CPU 使用率。
- %MEM：进程内存比例。
- COMMAND：进程路径和启动参数。

注意：
- 一次 CPU 数值不能证明进程卡死；应结合多次观察、界面状态和其他指标。
- CoreSimulatorService、SimLaunchHost 等辅助进程可能在设备关闭后仍存在。
- 不要因为看到辅助进程就直接强制终止。

## 7. 请求正常退出 Device Hub

```bash
osascript -e 'tell application "DeviceHub" to quit'
```

用途：通过 macOS AppleScript 请求 Device Hub 正常退出。

执行后可再次运行第 6 节的进程检查命令，确认 DeviceHub 主进程是否仍存在。

注意：
- 命令没有报错只表示退出请求已发送，不等于已确认进程退出。
- 若进程仍在，先记录 PID 和状态，再判断是否需要进一步处理。
- 本次对话已执行正常退出请求，但尚未收到退出后的进程检查结果。

## 8. Build 与自动化测试

### Build

项目 Build 命令应以当前 Xcode Scheme 和签名环境为准。常见的模拟器构建形式：

```bash
xcodebuild -project DailyWeeklyPlanner-iOS.xcodeproj -scheme DailyWeeklyPlanner -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

用途：编译 iOS Simulator 目标，不要求启动某台模拟器。

### 运行当前测试目标

本次实际使用的命令：

```bash
xcodebuild -project DailyWeeklyPlanner-iOS.xcodeproj -scheme DailyWeeklyPlanner -destination 'platform=iOS Simulator,id=B0BF2A94-6362-4E5C-AF98-3E6DB4D83870' CODE_SIGNING_ALLOWED=NO test > /tmp/dwp-ios-test.log 2>&1; result=$?; grep -E 'error:|warning:|Test Case|Executed |TEST SUCCEEDED|TEST FAILED|Testing failed' /tmp/dwp-ios-test.log | tail -50; echo "TEST_EXIT_CODE=$result"
```

查看完整日志末尾：

```bash
tail -60 /tmp/dwp-ios-test.log
```

本次实际结果：
- `TaskItemTests.testTaskItemInitializesWithPendingSyncState()`：Passed。
- `DailyWeeklyPlannerUITests.testAppLaunches()`：Passed。
- 命令结果：`TEST SUCCEEDED`，exit code 0。
- 整体耗时约 816.851 秒。

注意：UI Test 目前只验证 App 能启动，不验证 Tab 切换、任务新增、完成或删除。测试通过不能替代实体 iPad 的手动验收。日常开发不需要重复运行完整测试套件。

## 9. 实体 iPad 测试（设备型号已确认，部署待验证）

用户已决定在阶段性测试时使用实体 iPad 手动测试。已确认设备：
- iPad（第 10 世代），型号代码 MPQ13J/A。
- iPadOS 26.6.2。
- A14 Bionic，USB-C 接口（该世代官方规格）。

仍待确认：
- iPad 是否已通过 USB/无线方式连接 Mac 并被 Xcode 识别。
- Xcode Signing Team / Apple Account。
- 开发者模式和设备信任状态（按系统提示确认）。
- 项目 Bundle Identifier 与签名配置是否可用于该设备。

确认设备信息后，再补充本项目实际可执行的部署命令和首次安装步骤。不要提前假设签名 Team、设备名称或 iPadOS 版本。

## 10. 安全边界：暂时不要随意执行

以下操作可能清除数据、影响开发环境或造成难以恢复的状态，不属于常规诊断步骤：

- `xcrun simctl erase <DEVICE_UDID>`：抹除指定模拟器内容和数据。
- 删除 iOS Simulator Runtime。
- 删除整个 Xcode DerivedData 或 Xcode 安装目录。
- 对 DeviceHub / CoreSimulator 进程直接执行 `kill -9`。
- 执行来源不明的清理脚本或批量删除命令。

执行任何此类操作前，必须先说明目的、影响和备份方式，并取得用户确认。

## 11. 本次 Simulator 调查的当前结论

- iPhone 17 Simulator 曾出现 Planner Tab/按钮无响应。
- Safari 和 Settings 曾启动/切换缓慢；出现过 `MobileCal が予期しない理由で終了しました。` 提示。
- 模拟器已通过 `xcrun simctl shutdown` 关闭；随后 `list devices booted` 未列出已启动设备。
- `memory_pressure` 当时报告 72% free。
- DeviceHub 进程曾显示 26.8% CPU；之后发送了正常退出请求。
- DeviceHub 退出后的进程检查结果尚未提供。
- 根因：**Undetermined / To Confirm**。
- 处理决定：暂缓 Simulator 调查，继续功能开发；阶段性手动验收改用实体 iPad。


## 12. 实体 iPad 连接、签名与首次启动记录（2026-11-30）

### 查询 Xcode 可识别的设备

    xcrun xctrace list devices

用途：列出 Xcode Instruments / CoreDevice 可识别的实体设备及模拟器。

本次实体设备识别成功后的输出条目：

    Innovative Solutions IncのiPad (26.6.2) (00008101-001155EE1E87001E)

### 本次已验证的首次部署步骤

1. 使用支持数据传输的 USB-C 线将 iPad 直接连接 Mac；本次第一根线未能让设备显示，更换线缆后成功。
2. 解锁 iPad，在设备弹出“信任此电脑”提示时确认信任。
3. 在 Finder 左侧“位置”确认设备出现。
4. 执行 xcrun xctrace list devices，确认实体 iPad 已列出。
5. Xcode → Window → Devices and Simulators，确认设备显示 Available。
6. Xcode → Settings → Apple Accounts，登录 Apple Account。
7. 项目 → TARGETS → DailyWeeklyPlanner → Signing & Capabilities，配置 Development Team；本次使用 Xcode Managed Profile 和 Apple Development 证书。
8. 选择实体 iPad 作为运行目标并执行 Run。
9. 如果 iPadOS 提示 Developer App Certificate is not trusted，在 iPad 打开 Settings → General → VPN & Device Management，选择对应开发者 App 证书并执行 Trust。
10. 回到 Xcode 再次 Run；本次应用成功安装并启动。

### 本次设备与项目标识

- 设备：iPad（第 10 世代），型号代码 MPQ13J/A，iPadOS 26.6.2。
- Xcode 显示设备名称：Innovative Solutions IncのiPad。
- Bundle Identifier：com.ouyangxinwei.dailyweeklyplanner。
- Xcode：27.2（Build 27B52）。

### 常见提示的正确解释

- Screen Sharing Unavailable，提示设备需要 iOS/iPadOS 27.0+：这是屏幕共享功能的版本限制，不等于无法识别设备，也不等于无法安装或运行 App。本次 iPadOS 26.6.2 仍成功部署并启动。
- Developer App Certificate is not trusted：首次使用开发者证书时，按设备提示在 VPN & Device Management 中信任对应证书，然后重新运行。
- Signing for ... requires a development team：在 Signing & Capabilities 中选择可用的 Development Team；本次 Apple Account 登录后配置成功。

注意：不要将完整 Apple Account 邮箱、私密证书信息或凭据提交到 GitHub。不同 Xcode / iPadOS 版本的菜单文字可能略有变化。
