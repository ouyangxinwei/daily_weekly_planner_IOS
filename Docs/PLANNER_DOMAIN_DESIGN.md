# Planner Domain / 数据层设计（阶段 1）

依据：Web `src/planner/planner-domain.js`、`index.html`；规则见 `PLANNER_HOME_DESIGN.md` 第 12 节。

## 1. Domain

| 文件 | 内容 |
|---|---|
| `Domain/PlanPeriod.swift` | 7 种周期，rawValue 与 Web 一致；`basePeriod`（Web `RANDOM_BASE`）、`isRandom`；默认分类、字段长度限制 |
| `Domain/PlannerCalendar.swift` | 公历、周一开周、本地时区；`periodKey`（日 `yyyy-MM-dd` / 周=周一日期 / 月 `yyyy-MM` / 年 `yyyy`）；周日期、周期区间、按周期平移；完成键 `planId|period|periodKey`（UUID 小写） |
| `Domain/PlannerError.swift` | 校验与保存错误 |

## 2. SwiftData 模型

- `TaskItem` 新增：`periodRaw?`（nil = 旧 Unscheduled 记录）、`cycleId?`（仅随机计划）、`category?`、`priority = 1`、`dueAt?`、`archivedAt?`、`referenceURL?`。全部可选/有默认值 → 轻量迁移，不需要 `VersionedSchema`。
- `PlanCompletion`（新表）：`@Attribute(.unique) key`、`planID`、`periodRaw`、`periodKey`、`completedAt`、`syncState`。完成 = 存在记录；取消完成 = 删除记录。
- 旧记录 `isCompleted` 只用于 Unscheduled。

## 3. 可见性规则

`TaskItem.isVisible(in:on:)`：未归档；周期基类匹配；普通计划每个周期都显示；随机计划仅当 `cycleId == periodKey(所选日期)`。`dueAt` / `createdAt` / `updatedAt` 不参与。iOS 不删除过期随机计划（与 Web 的差异，已记录）。

## 4. Repository

`PlannerRepository`（协议，@MainActor）+ `SwiftDataPlannerRepository`：
- 查询：未归档计划、已归档计划、指定周期键集合的完成键。
- 写入：`create` / `update`（`PlanDraft.validated()` 校验：标题必填 ≤100、备注 ≤500、链接 http(s) ≤2048、优先级 1–5）；随机计划创建或改周期时以所选日期写入 `cycleId`。
- `toggleCompletion`（按周期实例）、`toggleLegacyCompletion`、`archive` / `unarchive`、`delete`（硬删除并级联删除完成记录；v1 无回收站）。
- 保存失败 `rollback` 并抛出 `PlannerError.saveFailed`。

## 5. 测试设计（已写未运行）

`PlannerCalendarTests.swift`：周期键格式、周日归属上一周、随机基类映射、随机计划仅在本周期可见、普通计划重复、完成按周期实例独立、草稿校验。
