# 整理、成绩、未来、备忘等个人模块（阶段 8，2026-12-10）

阶段 6 已确认：Web 的整理 / 成绩 / 未来 / 备忘与计划共用同一数据结构，iOS 用一套 `ModuleItem` 实现（见 `WORKSPACE_MODULES.md`）。本阶段按路线图逐项对照 Web 当前能力。

## 1. 逐项结论

| 项 | Web 当前能力 | iOS |
|---|---|---|
| 8.1 整理：分类、条目、详情、外部链接 | 分类（书籍、电子产品、软件/APP、网站、其他）、条目、参考链接 | 已实现；本阶段新增条目详情页（链接打开 / 分享、完成、归档、编辑、删除） |
| 8.2 整理：新增、编辑、搜索、筛选、归档 | 有 | 阶段 6 已实现 |
| 8.3 成绩：记录类型、指标、历史、趋势 | 只有分类（考试成绩、资格证书、学习成果、其他）+ 标题 / 备注；**没有分数指标、历史、趋势图** | 按 Web 实现为列表；指标与趋势记录为"待产品确认" |
| 8.4 未来：长期目标、计划节点、进度 | 分类（短期 / 中期 / 长期目标、人生愿望）+ 状态（待处理 / 进行中 / 已完成）+ 模块完成进度；**没有目标节点** | 按 Web 实现；节点记录为"待产品确认" |
| 8.5 备忘：快速创建、编辑、置顶、归档 | 创建、编辑、归档；**没有置顶**；有来源标签 `memoSourceModule` / `memoSourcePeriod`（来自一次性的"一星任务迁移"） | 已实现；本阶段新增来源字段与"From …"标签；置顶记录为"待产品确认"；一次性迁移不需要 |
| 8.6 本地持久化与隔离 | 每模块独立 LocalStorage 键 | 同一 SwiftData 存储，`moduleRaw` 隔离（阶段 6） |
| 8.7 图表、附件、文件链接 | 无图表、无附件；链接为 URL 字符串 | 不存附件；链接存 `referenceURL` 字符串；以后若加附件，文件放 App 沙盒 `Application Support/Attachments/<itemID>/`，模型只存相对路径 |
| 8.9 模块间搜索与导航 | 全局搜索（计划 + 6 模块，跳到第一个匹配） | 已实现：Modules 页搜索栏列出所有匹配；计划结果切到 Tasks 并选中，模块结果打开该模块并预填搜索 |

## 2. 不适合 / 暂不做（8.8）

- 成绩指标与趋势图、未来目标节点、备忘置顶：Web 没有，等产品确认需求后再设计（避免 iOS 与 Web 数据不一致）。
- 一星任务批量迁移到备忘：Web 的一次性历史数据迁移，iOS 新数据不需要。
- Web 全局搜索"直接跳到第一个结果"：iOS 改为显示全部结果（触屏上更直观）。

## 3. 数据字典（8.10）

`ModuleItem`（模块事项）

| 字段 | 类型 | 说明 | Web 对应 |
|---|---|---|---|
| id | UUID | 主键 | id |
| moduleRaw | String | work / language / organize / results / future / memo | 存储键区分 |
| title | String | 必填，≤100 | title |
| notes | String | ≤500 | note |
| referenceURL | String? | http(s)，≤2048 | referenceUrl |
| category | String | 模块分类之一 | category |
| statusRaw | String | 待处理 / 进行中 / 已完成 | status |
| priority | Int | 1–5，默认 1 | priority |
| dueAt | Date? | 日期与时间（选填） | dueAt |
| archivedAt | Date? | 归档时间 | archivedAt |
| completionKey | String? | `id|module`；整理为 `id|daily|yyyy-MM-dd` | completions 键 |
| memoSourceModule / memoSourcePeriod | String? | 备忘来源模块 / 计划周期 | 同名 |
| createdAt / updatedAt | Date | | 同名 |
| syncState | String | 本地同步标记 | — |

`ModuleCategory`：moduleRaw、name（≤30，模块内大小写不敏感唯一）、sortOrder、syncState。
