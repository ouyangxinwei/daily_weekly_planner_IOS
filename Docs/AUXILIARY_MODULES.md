# 开发日记、AI 工作管理等辅助模块（阶段 9，2026-12-10）

## 1. Web 盘点（9.1、9.4）

### 开发日记（`src/diary/diary.js`）

| 项 | Web 规则 |
|---|---|
| 字段 | id、date（`yyyy-MM-dd`，本地日期）、title（必填 ≤200）、category（tech 技术 / invest 投资 / language 语言 / life 生活 / other 其他）、tags（逗号或空格分隔，去重，最多 5 个）、duration_min（0–1440 整数，选填）、content |
| 浏览 | 周视图（周一开始）、日视图；关键词 + 分类搜索 |
| 存储与权限 | **只在云端**：Supabase RPC `planner_diary_list_week` / `list_day` / `search` / `create` / `update` / `delete`，需要慢慢计划账号登录；本地不保存 |

### AI 工作管理（`src/ai-management/ai-management-workspace.js`）

| 项 | Web 规则 |
|---|---|
| 存储 | LocalStorage `planner:ai-work-management:v1`，`schemaVersion 2`，无后端 |
| 工具字段 | id、shortName、fullName、url、primaryFunction、category、voiceSupport（yes / no / pending）、note、rating（1–5 或 null）、visible、clickCount、lastClickedAt、createdAt、updatedAt |
| 默认 | 分类：通用助手、搜索与研究、代码开发、办公与效率、内容创作、其他；10 个预置工具（ChatGPT、Claude、Gemini 等） |
| 功能 | 搜索、分类 / 评分筛选、排序（默认评分降序）、显示 / 隐藏、点击计数 |
| 备份 | 导出 `{format: "planner-ai-work-management-backup", formatVersion: 1, exportedAt, data}`；导入接受该包装或裸数据（schema 1/2），≤5 MB，**按 ID 合并**（本地多出的保留，同 ID 以文件为准），分类取并集 |

## 2. iOS 实现（9.2、9.3、9.5）

| 层 | 文件 |
|---|---|
| Domain | `Domain/AuxiliaryDomain.swift`：`DiaryCategory`、`DiaryRules`（标签、校验）、`VoiceSupport`、`AIToolSort`、`AIToolDefaults` |
| Model | `Models/AuxiliaryModels.swift`：`DiaryEntry`（含 `remoteID` / `syncState` 供以后同步）、`AITool`、`AIToolCategory` |
| Repository | `Repositories/AuxiliaryRepositories.swift`：`DiaryRepository`（按日期键查询、搜索、增改删）、`AIToolRepository`（预置、增改删、显示 / 隐藏、点击、分类、备份解析 / 合并 / 导出） |
| ViewModel | `ViewModels/AuxiliaryViewModels.swift`：`DiaryViewModel`、`AIToolsViewModel` |
| View | `Views/Auxiliary/DiaryView.swift`、`Views/Auxiliary/AIToolsView.swift` |

- 开发日记：周 / 日切换与翻页、本周回顾（篇数、总时长、分类分布）、关键词搜索（标题、内容、标签）、分类筛选、新增 / 编辑 / 删除确认。
- AI 工具：点击行打开网址并计数；左滑编辑 / 隐藏 / 删除；筛选、排序、显示已隐藏；新增分类；JSON 导入（合并预览确认）/ 导出。

## 3. 权限与数据范围（9.6～9.8）

| 功能 | iOS 当前 | 说明 |
|---|---|---|
| AI 工作管理 | 本地维护 | 与 Web 一致，纯本地；备份文件可在 Web / iOS 间互导 |
| 开发日记 | **本地维护（与 Web 不同）** | Web 只存云端且需要登录；iOS 在接入认证前先本地记录。阶段 12 接入 Supabase 后，再决定把本地日记上传（`remoteID` 为空的条目）还是只读云端 |
| 日记云端 RPC | 不调用 | 需要账号凭据；Web 当前用明文密码调用 RPC（Web README 记录的安全事项），iOS 不照搬，等阶段 12 统一认证方案 |
| 学习会议（`src/learning-meetings`） | 不做 / 后续评估 | 本地 JSON + .ics 导出 + AI 辅助导入，iOS 第一轮未纳入 |
| 公司管理、仓库管理、股票、Agent 工作台 | 不做 | 管理员 / 桌面管理能力；iOS 普通入口不暴露（9.7） |

Modules 页 Tools 分区的说明文字：数据只保存在本机，Web 的公司与管理员功能不在 iOS 提供。
