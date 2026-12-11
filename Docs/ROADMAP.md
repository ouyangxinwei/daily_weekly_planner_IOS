# Roadmap

## Product baseline and Web/iOS alignment

**Baseline date:** 2026-11-30  
**Web baseline repository:** [daily_weekly_planner](https://github.com/ouyangxinwei/daily_weekly_planner)  
**Baseline commit:** [95229d2ac576b78ac3a9e74e3d6858bf7eca963d](https://github.com/ouyangxinwei/daily_weekly_planner/commit/95229d2ac576b78ac3a9e74e3d6858bf7eca963d)

The current Web version at this baseline is the product reference for the iOS practice project. The near-term goal is to bring the iOS app's user-facing capabilities and behavior into reasonable alignment with this Web version.

- Use the Web product as it exists at the baseline above as the reference; do not redesign the iOS product independently without discussing the difference.
- If the Web project changes after this baseline, first assess whether the change is relevant to iOS and whether iOS should follow it. Keep the two clients aligned where practical.
- Do not preemptively redesign the iOS data layer for hypothetical future Web database changes.
- If a later Web revision changes database tables, columns, relationships, ownership, deletion semantics, or synchronization contracts, pause that specific integration decision and discuss the impact and migration/compatibility approach before changing iOS.
- Until such a change actually occurs, continue designing and implementing against the confirmed current Web behavior and data contract. Verify the live schema before implementing or changing remote data access; this baseline commit is a product/version reference, not a substitute for schema inspection.

## Phase 0 — Project skeleton and local environment verification

- [x] Create repository README and development documents.
- [x] Establish SwiftUI app, local model, and screen boundaries.
- [x] Add the Xcode project with app, unit-test, and UI-test targets.
- [x] Add local configuration example, optional local xcconfig include, and ignore rules.
- [x] Build on Mac mini with Xcode (Generic iOS Simulator and iPhone 17 Simulator).
- [x] Install and launch on an iOS Simulator.
- [x] Define a development-first workflow that does not depend on routine Simulator availability.
- [x] Confirm physical iPad connection, installation, and initial launch; full business-flow acceptance remains pending.
- [x] Confirm physical test device: iPad (10th generation), model MPQ13J/A, iPadOS 26.6.2.
- [x] Connect iPad, verify Xcode device recognition, configure signing, and install / launch the app.

## Phase 1 — Web/Supabase contract discovery

- [ ] Inspect Web data usage and current Supabase schema against the product baseline.
- [ ] Document DTO fields, IDs, timestamps, user ownership, and deletion behavior.
- [ ] Review RLS and Realtime configuration.
- [ ] Agree on conflict/version semantics before coding sync.

## Phase 2 — Local task MVP

- [x] Confirm Planner home design baseline: Today default, Monday week start, adaptive iPad two-column / iPhone single-column, optional plan time, archive in v1 and no trash.
- [x] Implement Planner home shell and Today / Week view switching (view state and date navigation; Today local records are now connected, while date-linked content remains next).
- [x] Connect Today to SwiftData; display existing local records in an explicitly unscheduled section, with empty state and create/complete actions.
- [x] Define date/period assignment using Web `period` / `cycleId` / `periodKey` semantics; cycle-specific completion is stored separately.
- [x] Implement Today / Week / Month / Year period views, week navigation and selected-period content.
- [x] Add adaptive iPad two-column layout with narrow-window / iPhone single-column fallback.
- [x] Complete local task create/edit/complete/archive/unarchive/delete flows and SwiftData repository persistence.
- [x] Add category, priority, dueAt/reminder, search, filtering and sorting behavior.
- [ ] Run local repository and SwiftData migration tests on the Mac mini; tests are written but not executed.
- [x] Implement task create/edit/delete/complete flows (runtime acceptance still pending).

## Phase 3 — Authentication and cloud access

- [x] Confirm and document the unified iOS login-screen design: username/password fields, Chinese/Japanese/English, and remembered language selection. See [LOGIN_DESIGN.md](LOGIN_DESIGN.md).
- [x] Inspect the existing Web authentication flow: username is passed directly to planner_login; no email mapping is used. Current checked-in SQL restricts login to oooo.
- [x] Confirm and document the existing custom PostgREST RPC contract (planner_login, username/password parameters, Boolean response).
- [x] Implement the unified SwiftUI username/password screen and retain the RPC integration behind an authentication interface.
- [x] Add a temporary local development login bypass; any input (including empty fields) enters Planner without network or credential verification.
- [ ] Reactivate cloud authentication by switching to PlannerAuthenticationService, configuring local Supabase values, and validating the live backend.
- [ ] Design a secure persistent session; the existing RPC returns only Boolean and does not issue a session/token.
- [ ] Add remote task repository, user-scoped authorization, and error handling after schema/RLS review.

## Phase 4 — Offline sync

- [ ] Add durable sync queue and retry/backoff.
- [ ] Implement idempotent upload and server acknowledgements.
- [ ] Add Realtime subscription lifecycle.
- [ ] Implement and test conflict resolution.

## Phase 5 — Product polish

- [ ] Chinese, English, and Japanese localization across the app.
- [x] Confirm login-screen language preference behavior: remember the user's last explicitly selected language. App-wide localization implementation remains pending.
- [ ] Accessibility and Human Interface Guidelines review.
- [ ] Expand unit/UI test coverage for completed business flows.
- [ ] Complete physical iPad acceptance checks for key user flows.
- [ ] TestFlight distribution.

## Deferred investigation

- [ ] iPhone 17 Simulator / Device Hub responsiveness issue — **Undetermined / To Confirm**. Do not block feature development; revisit only if Simulator automation or a specific task requires it.

## Later modules

Foreign language learning, development diary, organize, grades, future, memo, and company/business management are deferred until the core MVP is stable.


## Phase 0 实体设备部署状态更新（2026-11-30）

以下状态更新较早的 Phase 0 待办项：

- [x] 使用 USB-C 数据线连接实体 iPad；更换为支持数据传输的线缆后连接成功。
- [x] Finder / Xcode 识别实体 iPad（第 10 世代，iPadOS 26.6.2）。
- [x] 配置 Apple Account、Development Team、Xcode Managed Profile 和 Apple Development 签名。
- [x] 在 iPad 上信任开发者 App 证书。
- [x] Planner 首次成功安装并启动；用户确认实际操作不卡顿。
- [ ] 对核心业务流程进行阶段性实机验收：Tab 切换、任务新增、完成、删除等。
- [ ] 处理 Xcode 显示的两个界面配置 Issue：全部屏幕方向支持与 Launch Screen 配置。

Screen Sharing 当前因 iPadOS 26.6.2 低于该 Mac/Xcode 提示要求的 27.0 而不可用；这是屏幕共享限制，不作为部署阻塞项。Simulator / Device Hub 问题继续保持 Undetermined / To Confirm，并不阻塞开发。恢复工作请先阅读仓库根目录 HANDOFF.md。


## Development process and learning

- [x] Establish documentation index and ownership boundaries.
- [x] Document the AI-assisted feature development and approval workflow.
- [x] Document progressive Swift / SwiftUI / Xcode learning guidance.
- [x] Add a reusable feature record template.
- [ ] Apply the template to the first substantial feature implementation and review whether it is useful.


## 2026-12-04 — Login implementation follow-up

- [x] Add SwiftUI login screen with Chinese, Japanese, and English.
- [x] Persist the explicitly selected language locally.
- [x] Call the existing Web planner_login RPC without modifying the Web repository.
- [x] Keep the initial authenticated state in memory only; do not persist the password or claim a durable server session.
- [ ] Configure local Supabase URL / anon key and build on Mac mini.
- [ ] Verify valid and invalid credentials against the actual deployed backend.
- [ ] Manually accept the login flow on the physical iPad.
- [ ] Revisit persistent login only after a secure session/token contract is agreed.


## 2026-12-04 — Development login mode and deferred cloud connection

- [x] Keep the unified login screen and its username/password fields.
- [x] Introduce the PlannerAuthenticating boundary and DevelopmentAuthenticationService.
- [x] Make local development login the default; credentials are not checked and Supabase is not contacted.
- [x] Retain PlannerAuthenticationService and the existing planner_login RPC implementation for later activation.
- [ ] Configure and verify Supabase only when cloud authentication/data access work begins.
- [ ] Re-enable credential validation and production-grade session/user authorization before any release.


## 2026-12-10 — Planner home design confirmed

- [x] User approved the five primary design decisions and the detailed design baseline is recorded in [PLANNER_HOME_DESIGN.md](PLANNER_HOME_DESIGN.md).
- [x] Default landing view is Today; week starts Monday; iPad uses adaptive two-column layout; iPhone/narrow windows use one column; plan time is optional; v1 includes archive but no trash/recovery.
- [ ] Build the home shell and core navigation next. Uncertain details are explicitly listed in the design document and should not block independent work.
- Cloud authentication, Supabase database access, and sync remain deferred.


## 2026-12-10 — Planner home shell implementation

- [x] Add PlannerHomeView as the Tasks tab landing page.
- [x] Add Today / Week switching, previous/next day and week navigation, return-to-today, and Monday–Sunday date selection.
- [x] Keep the Week content explicitly marked as a placeholder until date/period mapping is implemented; no sample tasks are represented as persisted data.
- [x] Connect Today to existing SwiftData records, create and completion actions; see the 2026-12-10 Today local data connection entry.
- [ ] Complete date/period mapping, Week plan content, and adaptive iPad two-column layout in subsequent steps.
- Verification: source and project-file review performed; Xcode Build and tests not run in this environment.


## 2026-12-10 — Today local data connection

- [x] Connect Planner Today to the existing SwiftData TaskItem records.
- [x] Display legacy/local records as **Unscheduled**; do not infer a selected date or Web daily/weekly period from createdAt or dueAt.
- [x] Add a local create form for title and optional notes; no date or time is assigned.
- [x] Persist completion changes through TaskViewModel and retain the existing pending sync marker.
- [x] Add in-memory SwiftData unit tests for create, title validation, notes, and completion.
- [ ] Confirm Web plan period / cycle mapping before adding scheduled-date fields or selected-day filtering.
- [ ] Implement editing, archive, Week content, and adaptive iPad layout in later steps.
- Verification: source and diff review performed; Xcode Build / Unit Test and physical iPad acceptance are not run in the GitHub-connected environment.


## 2026-12-10 — Web / iOS 计划周期语义确认

- [x] 核对 Web 的 `period`、`cycleId`、`periodKey`、完成键和 `dueAt` 语义。
- [x] 用户确认 iOS 采用方案 A，与 Web 周期行为保持一致。
- [x] 记录普通周期计划跨周期重复显示、随机计划仅在创建周期有效、完成状态按周期独立、`dueAt` 仅为提醒/截止时间等规则，详见 [PLANNER_HOME_DESIGN.md](PLANNER_HOME_DESIGN.md) 第 12 节。
- [ ] 设计最小化的本地完成状态存储方案（包括旧 TaskItem 数据如何兼容）；先提交方案给用户确认，不要直接修改 SwiftData。
- [ ] 用户确认数据方案后，再实现正确的日/周周期筛选与周期独立完成状态。
- [ ] 完成 Week 计划内容、编辑/归档流程和 iPad 自适应双栏布局。
- 当前 Today 中的旧记录仍以 Unscheduled 展示；不能把 createdAt 或 dueAt 当成计划归属日期。
- 本次为规则确认和文档工作；没有新增 Swift 字段、SwiftData 模型、迁移或 Supabase 功能。

## 2026-12-10 — 阶段 0 代码现状盘点完成

- 盘点结果见 `Docs/PHASE0_INVENTORY.md`：工程配置、文件处置、Web→iOS 功能映射、差异决策、冻结实施顺序。
- 下一步：阶段 1 Domain / SwiftData 数据层。

## 2026-12-10 — 阶段 1 Domain / 数据层（代码已写，未验证）

- [x] `PlanPeriod`、`PlannerCalendar`、`PlannerError`（Domain）
- [x] `TaskItem` 扩展周期/分类/优先级/截止/归档/链接字段；新增 `PlanCompletion`
- [x] `PlannerRepository` + `SwiftDataPlannerRepository`
- [x] `PlannerCalendarTests`（只写未运行）
- 设计见 `Docs/PLANNER_DOMAIN_DESIGN.md`。Build / 测试：未执行（按当前开发策略后置）。

## 2026-12-10 — 阶段 2 Today / Week / iPad 双栏（代码已写，未验证）

- [x] `PlannerViewModel`：模式（Today / Week / Month / Year）、所选日期、可见计划（优先级降序）、按周期实例完成、错误提示、防重复保存
- [x] `PlannerHomeView` 重写：Today = daily + 当日随机；Week = weekly + 本周随机；Month / Year 同理；Unscheduled 独立区（仅 Today）；空状态；完成进度
- [x] `PlanEditorSheet`：周期、分类、优先级、可选截止时间、备注、参考链接；新增 / 编辑共用
- [x] `PlanRowView`、`PlanDetailView`；iPad（regular 宽度）`NavigationSplitView` 双栏，窄屏单栏回退
- Build / 测试：未执行（按当前开发策略后置）。

## 2026-12-10 — 阶段 3 计划生命周期（代码已写，未验证）

- [x] 编辑（左滑 / 长按 / iPad 详情）、删除确认（级联删除完成记录）、归档 / 取消归档
- [x] More 页 `MoreView` + `ArchivedPlansView`（恢复、永久删除）；v1 不做回收站
- [x] 保存中防重复点击（`isSaving`）
- 下一步：Mac mini 首次 Build / 测试修正，然后阶段 4。Build / 测试：未执行（按当前开发策略后置）。

## 2026-12-10 — 阶段 4 分类、优先级、时间与提醒（代码已写，未验证）

- [x] 4.1 Web 分类规则盘点与映射（`Docs/FIELD_CONTRACT.md`）
- [x] 4.2 分类管理：新增、重命名（同步计划）、拖动排序、删除并移动计划（More → Categories）；Web 无分类颜色，iOS 同样不做
- [x] 4.3 优先级 1–5（★ 显示）及 Web 五种排序方式，默认"未完成在前 + 优先级降序"
- [x] 4.4～4.6 计划时间 = 选填 `dueAt`（与 Web 一致，不另设字段）；周期归属与截止/提醒明确区分；逾期标红
- [x] 4.7 本地通知提醒（`ReminderScheduler`）与授权状态处理
- [x] 4.8 搜索 + 分类筛选 + 排序组合
- [x] 4.9 Web / iOS 字段契约表
- Build / 测试：未执行（按当前开发策略后置）。

## 2026-12-10 — 阶段 5 主导航与通用 UI 组件（代码已写，未验证）

- [x] 5.1～5.2、5.6、5.8 入口盘点、iPhone / iPad 导航方式、导航路径与返回行为（`Docs/NAVIGATION_AND_UI.md`）
- [x] Tab：Tasks / Modules / More；iOS 18+ iPad 可切换侧边栏；记住所选 Tab
- [x] 5.3～5.5、5.7 通用组件 `CommonUI.swift`：错误提示、删除确认、成功反馈、空状态、元数据标签、提交按钮；三个页面去掉重复 alert / 确认代码
- [x] UI Test 断言改为 `navigationBars["Planner"]`
- Build / 测试：未执行（按当前开发策略后置）。

## 2026-12-10 — 阶段 6 其他工作区功能（代码已写，未验证）

- [x] 6.1、6.5～6.9 Web 模块盘点：工作 / 外语任务 / 整理 / 成绩 / 未来 / 备忘与计划共用数据结构（`Docs/WORKSPACE_MODULES.md`）
- [x] 6.2～6.4、6.10、6.13 统一模块实现：列表、新增、编辑、完成、归档、删除、分类、状态、优先级、搜索、筛选、排序、清除已完成
- [x] 6.11 Modules 入口显示各模块未完成数量
- [x] 6.12 数据隔离（`moduleRaw`）、删除与导出边界
- [x] 6.14 公司、仓库、股票、Agent、天气等记录为不做 / 后续评估
- [x] 6.15～6.16 共享能力汇总、iOS / Web 功能对应表
- Build / 测试：未执行（按当前开发策略后置）。

## 2026-12-10 — 阶段 7 外语学习工作区（代码已写，未验证）

- [x] 7.1 Web 外语学习区 V2.1.0 盘点（`Docs/LANGUAGE_LEARNING.md`）
- [x] 7.2～7.6 学习首页、学习内容（语言/类型/单元/状态筛选、排序、搜索）、托业题库（套 → Test → Part → 分页作答判分）、练习中心、错题管理、学习记录、笔记
- [x] 7.7、7.10 Web 兼容 JSON 导入导出（V1/V2）；Markdown 导入与云同步记录为后续
- [x] 7.8～7.9 长文本排版、全部本地离线
- Build / 测试：未执行（按当前开发策略后置）。

## 2026-12-10 — 阶段 8 个人模块（代码已写，未验证）

- [x] 8.1～8.2 整理：条目详情页（链接打开 / 分享）；新增、编辑、搜索、筛选、归档沿用阶段 6
- [x] 8.3～8.5 对照 Web：成绩指标 / 趋势、未来节点、备忘置顶 Web 均没有，记录为待产品确认；备忘来源标签已实现
- [x] 8.6～8.7 持久化隔离、附件与链接存储方案
- [x] 8.8 暂不做清单
- [x] 8.9 全局搜索（计划 + 6 模块），结果可跳转
- [x] 8.10 模块说明与数据字典（`Docs/PERSONAL_MODULES.md`）
- Build / 测试：未执行（按当前开发策略后置）。

## 2026-12-10 — 阶段 9 开发日记、AI 工作管理（代码已写，未验证）

- [x] 9.1、9.4 Web 开发日记（云端 RPC）与 AI 工作管理（本地 schema 2、JSON 备份）盘点
- [x] 9.2～9.3 开发日记：本地记录、编辑、删除、周 / 日浏览、本周回顾、关键词 + 分类搜索
- [x] 9.5 AI 工具：浏览、维护、评分、显示 / 隐藏、点击计数、JSON 按 ID 合并导入与导出
- [x] 9.6～9.8 权限与数据范围（`Docs/AUXILIARY_MODULES.md`）；管理员 / 公司功能不暴露
- Build / 测试：未执行（按当前开发策略后置）。

## 2026-12-10 — 阶段 10 设置、备份恢复与数据管理（代码已写，未验证）

- [x] 10.1～10.2 More → Settings：语言、外观、启动时打开的标签
- [x] 10.3～10.4 与 Web 整体备份兼容的 JSON（含 iOS 扩展：语言学习、AI 工具、开发日记），通过「存储到文件」导出
- [x] 10.5～10.6 导入预览（逐部分数量与同 ID 冲突）、合并 / 覆盖所选部分、二次确认，未选部分不受影响
- [x] 10.7 无附件；20 MB 与 5000 条上限；缺失文件提示
- [x] 10.8 本机数据清除（逐部分确认；全部清除需输入确认文字）
- Build / 测试：未执行（按当前开发策略后置）。

## 2026-12-10 — 阶段 11 多语言、无障碍与交互（代码已写，未验证）

- [x] 11.1 文案盘点（约 430 条界面文案 + Domain 名称）
- [x] 11.2～11.3 `Localizable.xcstrings`：465 条，中 / 英 / 日三语；运行时提示、Domain 名称、导航标题统一走本地化
- [x] 11.4 日期、时区、日历规则说明（周期计算固定公历、周一、本地时区）
- [x] 11.5 图标按钮无障碍标签补齐；成功提示 VoiceOver 播报
- [x] 11.6～11.7 颜色与布局检查（只用系统语义颜色，无固定宽度）
- [x] 11.8 统一触感反馈、减弱动态效果适配
- 说明：`Docs/LOCALIZATION_AND_ACCESSIBILITY.md`。Build / 测试：未执行（按当前开发策略后置）。

## 2026-12-10 日终状态总览（本日开发告一段落）

| 范围 | 状态 |
|---|---|
| 主仓库路线图阶段 0 | 已完成 |
| 阶段 1～11（约 85～105 个子任务） | 代码已写入 `main`（最新 `398ec7c`），**未 Build、未测试** |
| 首次 Build / 测试修正 | 未开始，是下一项任务（步骤见 `HANDOFF.md` 第 6 节） |
| 阶段 12 Supabase 认证与远程数据（10 项） | 未开始，后置 |
| 阶段 13 离线同步、冲突、Realtime、发布（13 项） | 未开始，后置 |

暂缓待产品决定：学习会议模块、回收站、成绩趋势 / 目标里程碑 / 备忘置顶、本地开发日记是否上传云端。公司 / 仓库 / 股票 / Agent / 天气不做。


## 2026-12-11 — 最新整体状态审查与稳定化阶段

### 当前状态的解释
- 阶段 0–11 的主要功能代码已提交到 `main`；最近功能代码提交：`398ec7c034be70c6658de465c8b5be2c69942da0`。
- 本次状态盘点时 main HEAD：`59b8a726c734b5cc75d3e20ee635209befb843bd`。
- 阶段 0–11 的勾选表示对应代码/文档已完成编写或静态检查，不代表 Build、测试或用户验收通过。
- 2026-11-30 曾通过的 Build / 1 个 Unit Test / 1 个启动 UI Test 属于更早代码基线，不能当作 2026-12-10 大批功能的验证结果。
- 本轮未找到与功能提交 `398ec7c` 对应的 GitHub Actions workflow run。

### 已覆盖的功能范围
- 计划 Domain：7 种周期、Web 兼容 periodKey、周一开周、随机周期映射、按计划+周期+周期键独立完成状态。
- Planner：Today / Week / Month / Year、周期列表、创建/编辑/详情、完成、归档/恢复/永久删除、分类、优先级、截止时间/提醒、搜索/筛选/排序。
- 导航与通用 UI：Tasks / Modules / More、iPad 自适应双栏、通用错误/成功/空状态组件。
- 六个工作区：工作、外语任务、整理、成绩、未来、备忘。
- 外语学习：学习内容、TOEIC 题库、练习、错题、学习记录、笔记、JSON 导入导出。
- 个人辅助：开发日记、AI 工具管理、全局搜索。
- 设置与数据管理：语言/外观/启动标签、整体备份、导入预览、合并/覆盖、本机数据清除。
- 本地化与无障碍：约 465 个中/英/日文案键、VoiceOver、减弱动态效果、触感反馈。

### 稳定化阶段（建议作为 Stage 11.5；按顺序推进）
- [ ] 11.5.1 Mac mini 首次整体 Xcode Build；记录 Xcode 版本、Scheme、目标设备和完整结果。
- [ ] 11.5.2 运行现有 Unit Tests，修复编译/测试失败；不得把未运行测试标为通过。
- [ ] 11.5.3 检查旧 SwiftData 数据库升级：旧 TaskItem、可选字段默认值、新增模型注册、关系/唯一键与迁移失败回滚。
- [ ] 11.5.4 实体 iPad 验收核心计划流程：周期切换、完成状态、编辑、归档/恢复、删除、分类、搜索。
- [ ] 11.5.5 验证通知授权、提醒创建/更新/取消及应用重启后的状态。
- [ ] 11.5.6 验证备份导出/导入往返、合并/覆盖、重复导入、ID 映射、完成记录和 Web 全量备份互通。
- [ ] 11.5.7 验证外语学习 / TOEIC 关键流程与中英日、VoiceOver、动态字体、深色模式。
- [ ] 11.5.8 统一 README / HANDOFF / ROADMAP 的状态口径，处理已知跨端差异和待确认项。

### 已知差异与未决事项
- 随机计划：iOS 保留过期随机计划供历史查看并在周期视图中过滤；Web 会删除过期随机计划。当前记录为有意的 iOS 差异，仍需用户确认是否长期保留。
- Web 没有的成绩趋势、未来目标里程碑、备忘置顶、学习会议和回收站仍未纳入确认范围。
- 开发日记目前仅在 iOS 本地保存；后续是否上传云端待阶段 12 设计。
- Supabase 真实认证、Schema / RLS / 用户隔离、远程 CRUD、Session、同步队列、冲突解决和 Realtime 全部后置；当前不要提前接入。

### 后续阶段（暂不启动）
- Stage 12：核对真实 Supabase Schema / RLS / RPC，设计安全 Session，再实现远程数据访问。
- Stage 13：离线同步队列、幂等、重试、冲突处理、Realtime 与发布准备。
- 进入 Stage 12 前，必须先完成 Stage 11.5 的关键稳定化检查，并取得用户对云端实施方案的确认。

恢复入口：先读根目录 `HANDOFF.md` 最新状态总览，再按其中的 Mac mini 同步与首次 Build 步骤执行。
