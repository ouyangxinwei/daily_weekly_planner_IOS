# 外语学习工作区（阶段 7，2026-12-10）

依据：Web `src/language-learning/language-workspace.js`（外语学习区 V2.1.0，`schemaVersion 2`）及其 README。

## 1. Web 盘点（7.1）

| 项 | Web 规则 |
|---|---|
| 存储 | LocalStorage `personal-language-study-workspace:v1`（独立于计划 7 个模块，不访问 Supabase） |
| 页面 | 学习首页、学习内容、托业题库、练习中心、错题管理、学习记录、数据管理 |
| 内容 `items` | id、title(≤160)、language(英语/日语/德语/俄语/其他)、type(vocabulary/grammar/reading/listening/question/other)、category(≤60，默认未分类)、unit(≤60)、level(≤30)、prompt、answer、options[]、notes(解析)、status、lastStudiedAt、createdAt、updatedAt、exam? |
| 状态 | not_started 未学习 / learning 学习中 / completed 已完成 / review 需要复习 / mastered 已掌握；V1 `new`/`mistake` 映射到 not_started/review |
| 操作 `records` | start、complete、review、master、relearn → 对应状态；每次记录 itemId、title、language、type、action、status、at；删除内容时**保留**记录和笔记 |
| 笔记 `notes` | itemId、text(≤3000)、createdAt、updatedAt |
| 托业 `exam` | set / test / part(1 照片题、2 应答题、3 对话、4 独白) / number / groupStart / groupEnd；无 exam 时从 id `toeic-sNN-tN-ptN-qNNN` 推算；Part 1 每页 6 题、Part 2 每页 5 题、Part 3/4 每题组一页；作答保存在 `settings.toeic.picks` |
| 判分 | answer 以 A–D 开头且后面为结尾或标点才算正确字母 |
| 练习 | 从未掌握内容中随机抽取，需要复习的优先；首次打开未学习内容自动记为"开始学习" |
| 排序 | 最近学习（默认）、最近更新、创建时间、名称 |
| 导入导出 | JSON；导出带 `moduleType: language-workspace`；导入支持 V1/V2，≤5 MB，校验失败不改原数据，确认后整体替换 |

## 2. iOS 实现（7.2～7.6）

| 层 | 文件 |
|---|---|
| Domain | `Domain/StudyDomain.swift`：语言、类型（区块标题）、状态、操作、排序、`StudyExam.normalize`、`StudyText`（原文/题目拆分、选项解析、正确字母） |
| Model | `Models/StudyModels.swift`：`StudyItem`（保留 Web 字符串 id、托业字段、作答 `pick`）、`StudyRecord`、`StudyNote` |
| Repository | `Repositories/StudyRepository.swift`：增改删、记录操作、作答、笔记、`StudyBackup` 解析（V1/V2 升级规则）与 Web 兼容导出 |
| ViewModel | `ViewModels/LanguageStudyViewModel.swift`：7 个页签、筛选、练习抽题、托业索引与分页、进度文本 |
| View | `Views/LanguageLearning/LanguageStudyView.swift`（页签、各页、文件导入导出）、`StudyItemViews.swift`（行、状态徽章、学习内容主体、托业题、托业分页、详情与笔记、编辑表单） |

入口：Modules → Study → Language Learning Workspace（7.2）。与 Web 一致不提供"目录/课程"层级以外的结构：按语言、类型、单元、等级、状态筛选（7.3）；内容类型的区块标题随类型变化（7.4）；状态与记录（7.5）；"错题管理" = 需要复习列表，练习中心优先抽取（7.6）。Web 没有收藏功能，iOS 也不做。

## 3. 导入 / 同步（7.7、7.10）

- 已实现：Web 备份 JSON 的导入（Files 选择，校验 → 显示数量确认 → 整体替换）与导出（同格式，可在 Web 导入）。
- 规划：Markdown 学习内容导入暂不做（Web 也没有）；云同步按路线图阶段 12～13 再定，当前不参与。
- 数据格式：见第 1 节字段表；日期为 ISO 8601 字符串；导出包含 `schemaVersion: 2`、`moduleType`、`app`、`workspaceVersion`、`exportedAt`、`settings.toeic.picks`。

## 4. 长文本与离线（7.8、7.9）

- 长文本：正文、答案、解析、原文支持文本选择；阅读区域限制最大宽度 760pt，iPad 横屏也易读；编辑表单使用多行输入；托业原文默认折叠。
- 多语言：内容按原文显示（中文/英文/日文等），界面文字与 Web 一致使用中文。
- 离线：全部数据保存在本机 SwiftData，无网络依赖；没有远程资源需要缓存。

## 5. 与 Web 的差异

- Web 无法识别数据时以只读方式打开并可导出原始数据；iOS 导入失败时直接拒绝，不写入（本地数据始终为 SwiftData 结构）。
- Web 列表每页 10 条分页；iOS 使用连续滚动列表。
