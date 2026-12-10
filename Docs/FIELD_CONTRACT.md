# Web / iOS 计划字段契约（2026-12-10，阶段 4.9）

Web 依据：`src/planner/planner-domain.js`（`normalizePlan`、`normalizeCategories`、`sortPlans`、`getPlanList`）。Supabase 远程列名尚未核对，接入时（阶段 12）再补远程列。

## 1. 计划（Web `plan` ↔ iOS `TaskItem`）

| Web 字段 | iOS 属性 | 规则 / 差异 |
|---|---|---|
| `id` (string) | `id: UUID` | 完成键中使用小写 UUID 字符串 |
| `title` | `title` | 必填，≤100 |
| `note` | `notes` | ≤500 |
| `referenceUrl` | `referenceURL?` | ≤2048，http(s)。Web 会自动补 `https://`，iOS 当前要求用户输入完整 URL（差异，待定） |
| `period` | `periodRaw?` / `period` | 7 种周期 rawValue 一致；iOS `nil` = 旧 Unscheduled 记录（Web 无此状态） |
| `category` | `category?` | 必须在分类列表中，否则回退到分类列表第一项；iOS 旧记录 `nil` 视为 `未分类` |
| `status` (待处理/进行中/已完成) | — | iOS 暂未实现；完成状态按周期实例存于 `PlanCompletion` |
| `priority` | `priority` | 1–5，默认 1，非法值视为 1 |
| `dueAt` (`YYYY-MM-DDTHH:mm`，本地时间) | `dueAt: Date?` | 选填"日期与提醒时间"；**不决定周期归属**。iOS 没有另设"计划时间"字段，与 Web 一致 |
| `notifiedFor` | — | Web 用于避免重复提醒；iOS 使用系统本地通知（标识 = 计划 ID），保存时替换，不需要此字段 |
| `cycleId` | `cycleId?` | 仅随机计划；= 创建周期的 periodKey |
| `createdAt` / `updatedAt` | 同名 | 不决定周期归属 |
| `archivedAt` | `archivedAt?` | 归档时间 |
| — | `isCompleted` | 仅旧 Unscheduled 记录使用 |
| — | `syncState` | 本地同步标记，非远程列 |

## 2. 完成记录（Web `completions` ↔ iOS `PlanCompletion`）

键 `planId|period|periodKey`；Web 值为 `true`，iOS 存在记录即完成。

## 3. 分类（Web `categories: string[]` ↔ iOS `PlannerCategory`）

| 规则 | Web | iOS |
|---|---|---|
| 默认 | `学习、生活、健康、财务、兴趣、未分类` | 首次使用时写入默认值 + 计划中已用的分类 |
| 名称 | 去首尾空格，≤30，大小写不敏感唯一 | 同（`CategoryRules`） |
| 顺序 | 数组顺序 | `sortOrder`，可拖动排序 |
| 重命名 | 同步改计划 | 同 |
| 删除 | 计划移到目标分类 | 同；至少保留 1 个分类 |
| 颜色 | 无 | 无 |

## 4. 列表筛选 / 搜索 / 排序（Web `getPlanList`）

- 顺序：分类筛选（`all` 或分类名）→ 搜索（标题 + 备注 + 链接，小写包含）→ 排序。
- 排序：`priority-desc`（默认；未完成在前，再按优先级降序，稳定）、`default`、`title`、`created-desc`、`created-asc`。iOS 记住上次选择的排序方式（UserDefaults）。

## 5. 提醒

- iOS 使用 `UNUserNotificationCenter`；在编辑表单打开"日期与提醒时间"并保存时请求授权。
- 授权状态：未决定（显示"Allow reminders"）、已允许、已拒绝（提示到系统设置开启）。
- 保存 / 恢复归档时重排提醒；归档、删除时取消；只为未来时间排提醒。
