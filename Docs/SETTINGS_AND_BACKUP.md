# 本地设置、备份恢复与数据管理（阶段 10，2026-12-10）

## 1. 设置入口（10.1、10.2）

More → Settings（`Views/Settings/SettingsView.swift`），分三组：

| 分组 | 项 | 存储 |
|---|---|---|
| General | 语言（简体中文 / 日本語 / English） | `app.selectedLanguage`（与登录页共用，App 根视图据此设置 `locale`） |
| | 外观（跟随系统 / 浅色 / 深色） | `settings.appearance` → `preferredColorScheme` |
| | 启动时打开（上次 / Tasks / Modules / More） | `settings.defaultTab`；`last` 保留场景恢复的标签 |
| Data | 导出整体备份、导入备份、本机数据（数量与清除） | — |
| About | 版本、存储位置（仅本机） | — |

## 2. 备份格式（10.3）

与 Web「整体导出」（`exportFullBackup`）兼容，另加 iOS 扩展：

```json
{
  "app": "manman-planner", "backupType": "full", "backupVersion": 1,
  "appVersion": "x.y", "platform": "ios", "exportedAt": "ISO 8601",
  "modules": {
    "plan":  { "schemaVersion": 1, "moduleType": "plan", "categories": [], "plans": [], "completions": {"id|period|key": true}, "trash": [] },
    "work": {…}, "language": {…}, "organize": {…}, "results": {…}, "future": {…}, "memo": {…}
  },
  "ios": {
    "backupVersion": 1,
    "languageStudy": { Web 语言学习备份 },
    "aiTools": { Web AI 工作管理备份 },
    "diary": [ { "id", "date", "title", "category", "tags", "duration_min", "content", "createdAt", "updatedAt" } ]
  }
}
```

- 计划 / 工作区条目字段与 Web `normalizePlan` 一致；iOS 旧的无周期任务以 `period: daily` + `iosUnscheduled: true` 导出（Web 会忽略该标记，按每日计划处理）。
- iOS 没有回收站，`trash` 导出为空数组。
- 文件名：`manman_planner_full_backup_yyyyMMdd_HHmmss.json`，通过系统「存储到文件」分享（`fileExporter`）。

## 3. 导入（10.5、10.6）

1. 可接受：iOS / Web 整体备份，或 Web 单模块备份（`exportBackup`，无 `moduleType` 视为计划）。
2. 预览：来源（Web / iOS）、版本、导出时间；每个部分显示「文件 N 条 · 本机 M 条 · 同 ID K 条」，可逐项勾选。
3. 方式：
   - **合并**（默认）：按 ID 更新，本机独有的记录保留；分类取并集；完成记录取并集。
   - **覆盖所选部分**：先删除所选部分在本机的全部记录再写入，需二次确认。
4. 不会改动：未勾选的部分、以及文件中没有的部分（避免误删其他工作区数据）。
5. 特例：语言学习沿用 Web 规则，始终整体覆盖；AI 工具覆盖时保留并合并分类，不重新预置默认工具。
6. ID：Web 的非 UUID 字符串 ID 通过 SHA-256 映射为固定 UUID，重复导入同一文件会原地更新而不是重复新增；完成键随之改写为 iOS ID。
7. 导入计划后清除所有待发提醒，下次保存计划时重新安排。
8. 数据层失败时回滚本次导入的 SwiftData 变更（语言学习与 AI 工具由各自仓库单独保存）。

## 4. 附件、缺失文件和大文件（10.7）

- iOS 当前数据模型没有附件字段，备份只有 JSON；Web 也没有附件。以后加附件时，备份只记录引用，不内嵌二进制。
- 大小上限 20 MB（读取前先检查文件大小）；每部分最多 5000 条，与 Web 一致。
- 所选文件不存在或尚未从 iCloud 下载时提示，不导入。
- 导出失败时不生成文件（不会产生不完整备份）。

## 5. 清除本机数据（10.8）

More → Settings → 本机数据：

- 显示每部分本机记录数，勾选后「清除所选数据」→ 确认对话框列出将删除的部分。
- 「清除全部本机数据」需要输入「删除」两字确认。
- 清除只影响本机，无法撤销；AI 工作管理清除后，下次打开会恢复默认工具列表（与 Web 清空 LocalStorage 后一致）。

## 6. 验证

未执行（按当前开发策略后置）。测试代码：`BackupServiceTests.swift`（往返导出导入、Web 单模块合并与重复导入、非法文件、ID 映射）。
