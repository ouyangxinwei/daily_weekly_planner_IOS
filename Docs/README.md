# Documentation Index

本目录是 Daily Weekly Planner iOS 项目的正式文档入口。GitHub 仓库中的文档是项目规则、技术决策、开发过程、学习内容和验证结果的正式记录；聊天记录用于讨论，不替代项目记录。

## 建议阅读顺序

1. [项目 README](../README.md) — 项目目标、技术基线和当前状态。
2. [AGENTS.md](../AGENTS.md) — 协作规则、架构边界和审批要求。
3. [开发流程](DEVELOPMENT_WORKFLOW.md) — 从需求到提交的完整工作循环。
4. [学习指南](LEARNING_GUIDE.md) — Swift / SwiftUI / Xcode 的渐进式学习方式。
5. [开发指南](DEVELOPMENT_GUIDE.md) — Mac、Xcode、Build 和测试操作。
6. [路线图](ROADMAP.md) — 阶段目标与未完成事项。
7. [开发日志](DEVELOPMENT_LOG.md) — 实际开发、决策和验证结果。
8. [命令与故障排查](COMMANDS_AND_TROUBLESHOOTING.md) — 已验证命令和环境问题。

## 文档职责

| 文档 | 负责内容 |
|---|---|
| [LOGIN_DESIGN.md](LOGIN_DESIGN.md) | 已确认的 iOS 统一登录页面、输入行为、多语言和待确认认证接口事项 |
| [PLANNER_HOME_DESIGN.md](PLANNER_HOME_DESIGN.md) | Planner 主页面已确认的首页结构、日/周视图、iPad/iPhone 布局、第一版范围和保留事项 |\n| [ARCHITECTURE.md](ARCHITECTURE.md) | iOS 分层、模块边界和架构决策 |
| [DEVELOPMENT_WORKFLOW.md](DEVELOPMENT_WORKFLOW.md) | 需求分析、方案确认、实现、讲解、验证和提交流程 |
| [LEARNING_GUIDE.md](LEARNING_GUIDE.md) | Swift / SwiftUI / Xcode 渐进式学习 |
| [DEVELOPMENT_GUIDE.md](DEVELOPMENT_GUIDE.md) | 开发环境、日常操作、Build 和测试策略 |
| [DATA_SYNC.md](DATA_SYNC.md) | Web 与 iOS 共用 Supabase 的数据契约和同步原则 |
| [ROADMAP.md](ROADMAP.md) | MVP 阶段、优先级和待确认事项 |
| [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md) | 按日期记录实际开发、验证和决策 |
| [COMMANDS_AND_TROUBLESHOOTING.md](COMMANDS_AND_TROUBLESHOOTING.md) | 可复用命令、故障证据和排查结论 |
| [templates/FEATURE_RECORD_TEMPLATE.md](templates/FEATURE_RECORD_TEMPLATE.md) | 较完整功能的开发记录模板 |

## Web / iOS 文档边界

- Web 仓库负责 Web 产品本身，以及两端共享的产品规则、数据库/API 契约和跨端影响说明。
- 本仓库负责 iOS 原生实现、Swift/SwiftUI/Xcode 学习、iOS 测试和发布过程。
- 两端共享 Supabase 后端和经过确认的数据契约，不共享 UI 或客户端实现代码。
- Web 变化影响 iOS 时，在两端相关文档中记录影响和处理决定，不复制整套文档。

## 维护规则

- 方案讨论并确认后，再把决定写入对应文档。
- 过程性事实写入开发日志；长期有效的规则写入对应指南；未完成事项写入 Roadmap 或相关主题文档。
- 较完整功能使用模板；小改动可直接简要追加开发日志，不必为每个小任务创建独立文件。
- 不确定事项标记为「未完成 / 待确认」，同时写明原因和下一步；不得把计划写成已实现，也不得把未执行的测试写成通过。
