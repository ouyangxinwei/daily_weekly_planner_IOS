# 阶段 0：代码现状盘点（2026-12-10）

依据：主仓库 `docs/ios-development-roadmap-2026-12-10.md` 阶段 0；盘点基线为 iOS `main` 提交 `30e9882`。

## 1. 工程与配置

| 项 | 现状 |
|---|---|
| 技术栈 | Swift + SwiftUI + SwiftData，Swift Concurrency |
| 最低系统 | iOS 17.0 |
| 工程 | `DailyWeeklyPlanner-iOS.xcodeproj`，objectVersion 56，**显式文件引用**（手写 ID `A1…` BuildFile / `B1…` FileRef / `G1…` Group）。新增 Swift 文件必须同时编辑 `project.pbxproj` 四处：PBXBuildFile、PBXFileReference、Group children、Sources build phase |
| Target | App `DailyWeeklyPlanner`（Sources `F1…05`）、Unit Tests（`F1…07`）、UI Tests（`F1…09`） |
| 配置 | `Config/Project.xcconfig`、`Config.example.xcconfig`（不修改） |
| 登录 | `DevelopmentAuthenticationService` 免验证进入 |
| 云同步 | `SyncManager` 空 actor；Supabase 暂不接入 |

## 2. 文件清单与处置

| 文件 | 处置 |
|---|---|
| `App/DailyWeeklyPlannerApp.swift`、`App/AppEnvironment.swift` | 复用 |
| `Models/TaskItem.swift` | **修改**：增加周期/分类/优先级/截止/归档/链接字段（全部可选或带默认值，轻量迁移） |
| `Persistence/ModelContainerFactory.swift` | **修改**：注册 `PlanCompletion` |
| `ViewModels/TaskViewModel.swift` | 复用（旧 Unscheduled 记录与现有单元测试） |
| `ViewModels/LoginViewModel.swift`、`Views/LoginView.swift`、`Services/PlannerAuthenticationService.swift` | 复用 |
| `Views/Planner/PlannerHomeView.swift` | **重写**：Today / Week / Month / Year + Unscheduled |
| `Views/MainTabView.swift` | **修改**：More 页面挂归档列表 |
| `Views/Components/PlaceholderView.swift` | 复用 |
| `Views/Tasks/TaskListView.swift` | 遗留未引用，保留不删 |
| `Services/Sync/SyncManager.swift` | 后置（阶段云同步） |
| 测试 `TaskItemTests.swift`、`DailyWeeklyPlannerUITests.swift` | 复用；新增 `PlannerCalendarTests.swift`（只写不跑） |
| 新增 | `Domain/PlanPeriod.swift`、`Domain/PlannerCalendar.swift`、`Domain/PlannerError.swift`、`Models/PlanCompletion.swift`、`Repositories/PlannerRepository.swift`、`Repositories/SwiftDataPlannerRepository.swift`、`ViewModels/PlannerViewModel.swift`、`Views/Planner/PlanRowView.swift`、`Views/Planner/PlanEditorSheet.swift`、`Views/Archive/ArchivedPlansView.swift` |

## 3. Web → iOS 功能映射

| Web 功能 | iOS 现状 | 备注 |
|---|---|---|
| 计划：7 种周期（daily / daily_random / weekly / weekly_random / monthly / monthly_random / yearly） | 缺失 → 阶段 1～2 实现 | rawValue 与 Web 一致 |
| 周期完成（`planId|period|periodKey`） | 缺失 → 阶段 1 | 独立 `PlanCompletion` 表 |
| 计划字段：分类、优先级 1–5、截止 dueAt、备注、参考链接 | 部分（仅标题/备注） | 阶段 1～2 |
| 排序（优先级降序默认） | 缺失 → 阶段 2（默认优先级降序） | 其他排序方式后置 |
| 归档 / 取消归档 | 缺失 → 阶段 3 | |
| 回收站 | 不做（v1） | 删除需确认 |
| 工作、外语任务、整理、成绩、未来、备忘 | 阶段 6 已实现（未验证） | 见 `WORKSPACE_MODULES.md` |
| 外语学习工作区、开发日记 | 缺失 | 阶段 7、9 |
| AI 管理 | 不适用（v1） | |
| 云同步（Supabase） | 缺失 | 按路线图后置 |
| 登录 | 部分（开发模式免验证） | |

## 4. 已确认差异决策

- Web 会删除过期随机计划；iOS **不删除**，按所选日期的周期键过滤，可回看历史周期。
- 周从周一开始；`dueAt` / `createdAt` / `updatedAt` 不参与周期归属。
- 旧 `TaskItem`（无周期）显示在 Unscheduled 区，完成状态仍用 `isCompleted`。

## 5. 冻结实施顺序

1. 阶段 1：Domain（PlanPeriod、PlannerCalendar、PlannerError）→ 模型扩展 + PlanCompletion → Repository。
2. 阶段 2：PlannerViewModel → Today / Week（+Month / Year）→ 编辑表单 → iPad 双栏。
3. 阶段 3：编辑、删除确认（级联删除完成记录）、归档 / 取消归档、归档列表。

## 6. 风险

- 当前阶段不 Build、不测试：`project.pbxproj` 手工编辑与 Swift 编译错误将在后置测试阶段暴露。
- SwiftData 轻量迁移依赖新字段可选/有默认值，未在设备上验证。
