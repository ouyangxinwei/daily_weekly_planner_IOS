# 工作区模块范围与实现（阶段 6，2026-12-10）

依据：Web `src/planner/planner-domain.js`（`MODULE_CATEGORIES`、`completionKey`、`getPlanList`、`GLOBAL_SEARCH_MODULES`）、`src/planner/planner-core.js`、`src/planner/README.md`。

## 1. Web 盘点结论（6.1、6.5～6.9）

Web 的计划页面包含 7 个子模块：计划 + 工作、学习记录（外语任务）、整理、成绩、未来、备忘。后 6 个模块**与计划共用同一数据结构**（`normalizePlan`），区别只在：

| 模块 | Web 存储键 | 默认分类 | 完成键 | 周期 |
|---|---|---|---|---|
| 工作 work | `personal-work:v1` | 待处理、进行中、已完成、工作记录、会议、其他 | `id|work`（永久） | 无（界面隐藏周期） |
| 外语任务 language | `personal-language:v1` | 英语、德语、俄语、日语、其他 | `id|language` | 无 |
| 整理 organize | `personal-organizer:v1` | 书籍、电子产品、软件/APP、网站、其他 | `id|daily|yyyy-MM-dd`（**每天重置**） | 无 |
| 成绩 results | `personal-results:v1` | 考试成绩、资格证书、学习成果、其他 | `id|results` | 无 |
| 未来 future | `personal-future:v1` | 短期目标、中期目标、长期目标、人生愿望、其他 | `id|future` | 无 |
| 备忘 memo | `personal-memo:v1` | 待整理、工作、外语学习、整理、成绩、未来、计划、其他 | `id|memo` | 无 |

- 字段：标题 ≤100、备注 ≤500、参考链接、分类、状态（待处理 / 进行中 / 已完成）、优先级 1–5、日期时间 `dueAt`、归档、创建 / 更新时间。
- 备忘额外有 `memoSourceModule` / `memoSourcePeriod`：Web 支持把各模块优先级为 1 的事项批量移入备忘。
- 6.5 边界：这里的"外语任务"是计划式任务列表；独立的外语学习工作区（`src/language-learning`）属于阶段 7。

## 2. iOS 实现（6.2～6.4、6.10、6.11、6.13）

| 层 | 文件 |
|---|---|
| Domain | `Domain/WorkspaceModule.swift`：6 个模块、默认分类、Web 存储键、完成键；`ItemStatus` |
| Model | `Models/ModuleItem.swift`：`ModuleItem`（`moduleRaw` 区分模块、`completionKey` 记录完成）、`ModuleCategory`（按模块的分类） |
| Repository | `Repositories/ModuleRepository.swift`：`ModuleRepository` 协议 + `SwiftDataModuleRepository`（每个实例只读写一个模块） |
| ViewModel | `ViewModels/ModuleViewModel.swift`；`CategoryManaging` 协议让计划与模块共用分类管理 |
| View | `Views/Modules/ModulesView.swift`（入口 + 未完成数量）、`Views/Modules/ModuleWorkspaceView.swift`（列表、编辑表单） |

功能：新增 / 编辑 / 完成 / 归档 / 恢复 / 删除（确认）；分类、状态、优先级；搜索 + 分类筛选 + 状态筛选 + 五种排序；显示归档；清除已完成（确认）；分类管理；空状态、无结果状态、成功反馈、错误提示。

规则：完成 ⇒ 状态设为"已完成"；取消完成 ⇒ "已完成"回到"待处理"；编辑表单把状态改为"已完成"等同于完成。

## 3. 数据隔离、导出与删除（6.12）

- 所有模块在同一 SwiftData 存储，以 `moduleRaw` 隔离；Repository 按模块过滤，模块间不互相读写。
- 删除事项为硬删除（v1 无回收站）；删除分类时事项移到目标分类。
- 导出 / 备份恢复在阶段 10 统一实现；远程同步在阶段 12～13。

## 4. 不做 / 后续评估（6.14）

| Web 功能 | 决定 |
|---|---|
| 公司管理（`src/company`，经营看板、客户、项目交付等） | 不做：桌面管理类功能，不适合 iPhone / iPad 第一轮 |
| 仓库管理（`src/repository-management`）、股票（`src/stock`）、Agent 工作台（`src/agent`） | 不做 / 后续评估 |
| AI 工作管理（`src/ai-management`）、学习会议（`src/learning-meetings`） | 阶段 9 评估 |
| 天气（`src/weather`） | 不做 |
| 备忘"把优先级 1 事项批量移入备忘" | 后续评估 |
| 跨模块全局搜索（Web `findGlobalSearchMatch`） | 后续评估（阶段 11） |

## 5. 跨模块共享能力（6.15）

`CommonUI.swift`（错误提示、确认、反馈、空状态、标签、提交按钮）、`PlanListOptions` / `PlanSortMode`（搜索、排序）、`CategoryRules` + `CategoryManagerView`（泛型分类管理）、`PlanDraft` 字段校验、`PlannerCalendar`（整理模块的每日完成键）。

## 6. iOS / Web 功能对应（6.16）

| Web | iOS 状态 |
|---|---|
| 计划（7 周期） | 已实现（阶段 1～4） |
| 工作 / 外语任务 / 整理 / 成绩 / 未来 / 备忘 | 已实现（本阶段，未验证） |
| 外语学习工作区 | 阶段 7 |
| 开发日记、AI 工作管理 | 阶段 9 |
| 公司、仓库、股票、Agent、天气 | 不做 / 后续评估 |
| 备份恢复 | 阶段 10 |
| 云同步 | 阶段 12～13 |
