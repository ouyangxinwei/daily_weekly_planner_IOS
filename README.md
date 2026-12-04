# Daily Weekly Planner iOS

原生 iOS 客户端项目，基于 SwiftUI，计划与 Web 端 `daily_weekly_planner` 共享 Supabase 后端。

## 项目状态

**当前阶段：项目骨架已建立，正在推进本地 MVP 开发。**

当前仓库已建立可持续扩展的目录、架构边界和开发文档，并已在 Mac mini / Xcode 环境完成构建、启动和基础自动化测试。认证、完整任务 CRUD、离线同步、Realtime、多语言和完整业务 UI 测试仍未完成。

**开发原则：AI 辅助实现 + 用户参与决策 + 渐进式学习 + 实体 iPad 阶段性验收。** 不要求用户先系统学完 Swift；每次开发结合真实代码解释关键技术和文件职责。 iOS Simulator 不再是日常开发的前置条件；Simulator 故障不会阻塞已确认的设计、代码和文档工作。

## 技术基线

| 层级 | 技术 | 说明 |
|---|---|---|
| UI | SwiftUI | 原生声明式界面 |
| 最低系统版本 | iOS 17.0 | 使用现代 SwiftUI / Observation 能力 |
| 本地持久化 | SwiftData | 离线优先的本地数据源 |
| 云端 | Supabase PostgreSQL | 与 Web 端共享实例 |
| 认证 | 可替换的认证服务接口 | 当前默认使用本地 DevelopmentAuthenticationService，免账号验证进入 Planner；保留 Web planner_login RPC 实现，云端连接稍后启用 |
| 网络 | Supabase Swift SDK | 通过 Swift Package Manager 管理 |
| 并发 | Swift Concurrency | async/await、Task、Actor |
| 测试 | XCTest / XCUITest | 单元测试与 UI 测试 |
| 开发工具 | macOS、Xcode | 实际版本以本地验证记录为准 |

> 当前本地验证环境：Mac mini M2（8 GB）；Xcode 27.2（Build 27B52）；iOS Simulator Runtime 27.2；测试设备曾使用 iPhone 17 Simulator。以上为本次会话实际环境记录，不构成其他开发机器的最低要求。

## 实体 iPad 测试设备

- 设备：iPad（第 10 世代），型号代码 MPQ13J/A。
- 系统：iPadOS 26.6.2（用户提供）。
- 芯片：A14 Bionic。
- 设备已确定为阶段性手动验收目标；USB 连接、Xcode 识别、签名和首次安装尚待验证。

## 快速开始

### 前置要求

- macOS 与兼容版本的 Xcode
- iOS 17.0+ 的实体设备或模拟器
- Supabase 项目（接入云端功能时需要）

### 获取项目

```bash
git clone https://github.com/ouyangxinwei/daily_weekly_planner_IOS.git
cd daily_weekly_planner_IOS
```

### 云端连接（暂缓）

当前开发阶段不需要配置 Supabase。登录页面使用本地开发模式，点击登录即可进入 Planner，不检查用户名/密码，也不会发起网络请求。

后续启用云端认证和数据库时，再从 Supabase Dashboard 获取 Project URL 与 anon/publishable key，复制 `Config/Config.example.xcconfig` 为本地 `Config/Config.xcconfig` 并填写。该文件已被 `.gitignore` 忽略。不得在 iOS 客户端使用 Service Role Key，也不得提交真实密钥。

项目保留 `PlannerAuthenticating` 接口和 `PlannerAuthenticationService` RPC 实现，供后续接入现有 `planner_login`。当前默认实现是 `DevelopmentAuthenticationService`。此免验证模式仅用于开发，不能用于正式发布。

### 打开项目

```bash
open DailyWeeklyPlanner-iOS.xcodeproj
```

首次打开时请检查 Signing & Capabilities 中的 Team 和 Bundle Identifier。日常开发不要求每次启动 Simulator；需要进行阶段性手动验收时，优先部署到用户的实体 iPad。

## MVP 范围

1. 登录入口：统一登录界面保留 username/password；当前开发阶段免验证进入 Planner。后续再启用 Web 现有 planner_login RPC，并核实线上数据库与 Session 安全方案。
2. 任务管理：创建、编辑、删除、完成状态和优先级。
3. 数据同步：与 Web 端约定的 tasks 数据契约双向同步。
4. 离线支持：本地优先写入，网络恢复后同步。
5. 多语言：中文、英文、日文。

后续再评估外语学习、开发日记、整理、成绩、未来、备忘及公司业务管理等模块。

## 数据同步原则

目标策略为“离线优先 + 云端同步”，但需要分阶段验证：

- 用户操作先写入本地持久化层。
- 同步服务负责上传待同步变更并处理重试。
- Realtime 事件作为云端变更通知，不能未经校验直接覆盖本地未同步修改。
- 冲突策略、版本字段、删除语义、幂等键及用户隔离规则，必须先与 Web 端及 Supabase Schema 对齐。
- Last Write Wins 只有在统一时间戳/版本规则和冲突边界明确后才可启用；不能仅依赖客户端设备时间。
- 数据库 Schema、索引、RLS、触发器或 Edge Function 变更，必须评估 Web/iOS 两端影响。

详见 [Docs/DATA_SYNC.md](Docs/DATA_SYNC.md)。

## 与 Web 端协作

- Web 仓库：[daily_weekly_planner](https://github.com/ouyangxinwei/daily_weekly_planner)
- iOS 仓库：[daily_weekly_planner_IOS](https://github.com/ouyangxinwei/daily_weekly_planner_IOS)
- 后端：计划使用同一个 Supabase 项目和 PostgreSQL 数据库。

Swift 模型不能直接假设与 Web JavaScript 对象完全等价。字段命名、可空性、枚举、时间格式、主键、用户归属、软删除和同步元数据应以实际数据库 Schema 与 API 契约为准。

## 开发规范

- 本练习项目只使用 `main`：日常开发、修复和文档维护均直接提交到 `main`。
- 不创建常规功能分支或修复分支，不要求 Pull Request；每次提交保持小步、可检查。
- 提交信息：Conventional Commits，例如 `feat: add task list view`。
- 遵循 [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/)。
- 不提交本地密钥、用户数据、构建产物和 Xcode 用户状态文件。
- 每个阶段记录实现内容、验证方式、结果和未完成事项。
- 重大实现修改前先说明方案、影响文件和风险，并取得用户明确确认。
- 不要求每次小改动都运行完整测试。Build、Unit Test、UI Test 按阶段和风险选择执行。
- 实体 iPad 是阶段性手动验收设备；具体型号、iPadOS、签名与部署设置待确认。
- Simulator 仅作为可选的开发/自动化测试工具。其故障记录为待调查事项，不阻塞日常开发。

## 最近验证记录

详细记录见 [Docs/DEVELOPMENT_LOG.md](Docs/DEVELOPMENT_LOG.md)。

- Xcode Build：成功（Generic iOS Simulator 与 iPhone 17 Simulator）。
- 自动化测试：一次 `xcodebuild test` 成功；其中 1 个 Unit Test 和 1 个基础 App Launch UI Test 通过。
- 手动交互：Planner 的 Tab 与按钮曾无响应；重启 Simulator 后系统 App 的响应有所恢复，但启动/切换仍有明显延迟，并出现 MobileCal 意外退出提示。**原因未确认，调查暂缓。**
- Mac 检查时 `memory_pressure` 报告系统空闲内存比例 72%；这只是当时的快照，不能据此断定之前没有资源问题。
- DeviceHub 曾报告 26.8% CPU；请求正常退出后尚未取得退出后的进程检查结果。
- 自动化测试通过不等于 Tab 切换、任务新增/完成/删除等实际交互已验证。

## 文档

文档导航入口：[Docs/README.md](Docs/README.md)。

- [登录页面设计](Docs/LOGIN_DESIGN.md)\n- [开发流程](Docs/DEVELOPMENT_WORKFLOW.md)
- [渐进式学习指南](Docs/LEARNING_GUIDE.md)
- [功能开发记录模板](Docs/templates/FEATURE_RECORD_TEMPLATE.md)
- [架构说明](Docs/ARCHITECTURE.md)
- [开发指南](Docs/DEVELOPMENT_GUIDE.md)
- [数据同步设计](Docs/DATA_SYNC.md)
- [开发路线图](Docs/ROADMAP.md)
- [开发与验证日志](Docs/DEVELOPMENT_LOG.md)
- [命令与故障排查知识库](Docs/COMMANDS_AND_TROUBLESHOOTING.md)

## 许可证

MIT，详见仓库根目录 `LICENSE`。


## 最新进展（2026-11-30：实体 iPad 首次运行成功）

- 已通过支持数据传输的 USB-C 线连接 Mac mini；更换数据线后 Finder 和 Xcode 均识别设备，用户在 iPad 上点击了“信任此电脑”。
- Xcode Devices and Simulators 显示实体设备为 Available：iPad (10th generation)，iPadOS 26.6.2。
- Xcode Apple Accounts 已登录 Apple Account；项目已选择个人开发 Team，并生成 Xcode Managed Profile 与 Apple Development 签名证书。
- 首次启动时，iPad 提示开发者 App 证书未受信任。用户在 iPad 的 Settings → General → VPN & Device Management 中信任该开发者证书后，应用成功打开。
- 用户确认 Planner 已在实体 iPad 上打开，实际操作不卡顿。此为本次手动观察结果，不代表所有业务流程均已验收。
- Xcode 的 Screen Sharing 提示要求 iPadOS 27.0 或以上；这只影响屏幕共享功能，本次并未阻止应用安装和启动。
- 两项 iPad 界面配置 Issue（全部屏幕方向、Launch Screen 配置）仍待单独检查；当前未记录为已修复。

恢复开发时请先阅读 [Docs/README.md](Docs/README.md) 和根目录 [HANDOFF.md](HANDOFF.md)，再按 HANDOFF 中步骤同步本地 main 并继续。


## 最新进展（2026-12-04：登录页面初版已实现）

- 新增 SwiftUI 统一登录页面，支持中文、日本语、English；用户主动选择的语言保存在本地，下次启动恢复。
- 登录请求通过 URLSession 调用现有 planner_login RPC，不使用 Supabase Auth，也不修改 Web 后端。
- 登录成功后进入现有 Planner 主界面；由于 RPC 只返回 Boolean，当前登录状态仅保存在 App 运行内存中，重新启动 App 需要再次登录。
- 密码不会写入 UserDefaults、SwiftData 或日志；请求完成后清空密码输入。
- 当前实现已提交 GitHub；尚未在用户 Mac mini 上执行 Xcode Build，也未进行实体 iPad 登录验收。
- 登录前需要在本地 Config/Config.xcconfig 配置 Supabase URL 和 anon/publishable key；不得使用 Service Role Key。


## 最新进展（2026-12-04：切换为本地免验证开发模式）

- 用户确认暂时不需要账号验证，优先推进 Planner 本地功能开发。
- 登录界面继续保留；点击登录即可进入 Planner，用户名和密码可以留空。
- 保留 `PlannerAuthenticating` 接口及 `PlannerAuthenticationService` 的 Web RPC 实现，当前默认使用不访问网络的 `DevelopmentAuthenticationService`。
- Supabase 配置、云数据库连接、认证 Session 和同步暂缓，待后续阶段补齐。
- 该免验证模式仅限开发，正式发布前必须切换为真实认证并落实用户授权。
