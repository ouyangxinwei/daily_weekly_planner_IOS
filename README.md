# Daily Weekly Planner iOS

原生 iOS 客户端项目，基于 SwiftUI，计划与 Web 端 `daily_weekly_planner` 共享 Supabase 后端。

## 项目状态

**当前阶段：项目骨架搭建中（MVP 尚未实现）。**

当前仓库先建立可持续扩展的目录、架构边界和开发文档。认证、任务 CRUD、离线同步、Realtime、多语言和自动化测试均按路线图逐步实施，不代表已经完成。

## 技术基线

| 层级 | 技术 | 说明 |
|---|---|---|
| UI | SwiftUI | 原生声明式界面 |
| 最低系统版本 | iOS 17.0 | 使用现代 SwiftUI / Observation 能力 |
| 本地持久化 | SwiftData | 离线优先的本地数据源 |
| 云端 | Supabase PostgreSQL | 与 Web 端共享实例 |
| 认证 | Supabase Auth | 邮箱/密码与 Session 持久化 |
| 网络 | Supabase Swift SDK | 通过 Swift Package Manager 管理 |
| 并发 | Swift Concurrency | async/await、Task、Actor |
| 测试 | XCTest / XCUITest | 单元测试与 UI 测试 |
| 开发工具 | macOS 14+、Xcode 15+ | 以实际 Xcode 项目设置为准 |

> 具体 Xcode、Swift、SDK 和依赖版本以项目文件及后续兼容性验证结果为准。

## 快速开始

### 前置要求

- macOS 14.0+
- Xcode 15.0+
- iOS 17.0+ 模拟器或真机
- Supabase 项目（接入云端功能时需要）

### 获取项目

```bash
git clone https://github.com/ouyangxinwei/daily_weekly_planner_IOS.git
cd daily_weekly_planner_IOS
```

### 配置 Supabase

1. 在 Supabase Dashboard 获取 Project URL 和 anon/publishable key。
2. 复制 `Config/Config.example.xcconfig` 为本地 `Config/Config.xcconfig`。
3. 在本地配置文件中填写项目值。
4. 不要提交真实密钥、Service Role Key 或其他服务端凭据。

项目入口文件为 `DailyWeeklyPlanner-iOS.xcodeproj`。当前尚未集成 Supabase SDK，配置文件先作为后续云端接入的准备；本地任务列表和 SwiftData 持久化骨架不依赖 Supabase 密钥。

### 打开项目

```bash
open DailyWeeklyPlanner-iOS.xcodeproj
```

选择 iOS 17.0+ 模拟器后运行（⌘R）。首次打开时请检查 Signing & Capabilities 中的 Team 和 Bundle Identifier。当前工程尚未在 macOS/Xcode 环境实际构建验证，首次构建结果需要记录到 Roadmap。

## MVP 范围

1. 用户认证：邮箱/密码登录、Session 持久化。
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

## 文档

- [架构说明](Docs/ARCHITECTURE.md)
- [开发指南](Docs/DEVELOPMENT_GUIDE.md)
- [数据同步设计](Docs/DATA_SYNC.md)
- [开发路线图](Docs/ROADMAP.md)

## 许可证

MIT，详见仓库根目录 `LICENSE`。
