# Learning Guide — Swift, SwiftUI and Xcode

## Learning objective

本项目采用「做中学」方式。用户有多年软件开发经验，但不要求在开始 iOS 功能开发前系统学完 Swift 或 Apple 平台知识。学习内容围绕当前真实代码和当前操作展开。

## 1. Learning principles

1. 先理解功能和整体结构，再逐步理解语言细节。
2. 每次只引入完成当前任务所必需的新概念。
3. 优先解释项目中真实出现的代码，不堆砌脱离项目的理论。
4. 用已熟悉的 Java、TypeScript、React 等概念做适度类比，同时说明类比的边界。
5. 代码生成后说明关键文件、主要类型、数据流和修改原因。
6. 遇到错误时，先解释错误代表什么、可能发生在哪一层，再介绍修复。
7. 将反复出现的知识补充到本指南或故障排查文档，避免每次从头解释。

## 2. Three learning levels

| Level | What to learn | Expected outcome |
|---|---|---|
| 必须理解 | 功能目的、页面结构、数据来源、状态变化、关键文件职责 | 能描述功能如何工作并参与验收 |
| 简单理解 | SwiftUI 声明式 UI、状态管理、SwiftData、async/await、依赖注入、测试方式 | 能读懂主要代码，理解技术选择 |
| 暂时不必深入 | 高级泛型、复杂协议设计、宏、底层调度、Swift runtime 等 | 遇到实际需求时再学习，不作为开工门槛 |

## 3. Familiar concepts and useful comparisons

- **Swift**：Apple 平台的主要应用开发语言。可与 Java / TypeScript 对照学习，但类型系统、可选值、值语义和并发模型并不完全相同。
- **SwiftUI**：声明式 UI 框架。可把它与 React 的组件化和状态驱动渲染作初步类比；两者的生命周期、状态传播和渲染机制不同，不能简单等同。
- **View**：描述界面结构和交互的 SwiftUI 类型；尽量保持轻量，不把复杂业务流程都写进 View。
- **ViewModel / Observable state**：负责界面需要的状态和交互协调；具体采用何种 Observation 写法，以项目当前实现为准。
- **SwiftData**：Apple 平台本地持久化技术；可先从模型、查询、保存和迁移理解，不必一开始深入底层存储。
- **Xcode**：Apple 平台 IDE，可类比熟悉的 IntelliJ IDEA 等开发环境；负责项目、编译、签名、设备运行和调试。
- **iOS Simulator**：用于模拟 iOS 设备的测试环境；不是本项目日常开发的前置条件，阶段性真实体验以实体 iPad 验收为主。
- **XCTest / XCUITest**：分别用于单元测试和 UI 自动化测试；测试覆盖范围必须按实际断言理解。

## 4. What an implementation explanation should include

每次生成或修改较重要的代码，至少说明：

1. **改了什么**：文件路径和每个文件的职责。
2. **为什么这样改**：对应的需求、设计理由和替代方案（如有）。
3. **怎么运行**：是否需要打开 Xcode、选择 Scheme / 设备、点击 Run，或执行命令。
4. **怎么看结果**：预期界面、日志或测试输出。
5. **要注意什么**：已知限制、潜在副作用、未覆盖场景。
6. **学到了什么**：本次最值得掌握的 1–3 个概念。

小改动可以简短说明；复杂功能应配合流程图、数据流或分步骤解释，不需要为了形式而重复模板。

## 5. Xcode operation guidance

当操作需要在 Xcode 中完成时，说明应包含：

- 从哪里打开项目或设置（例如 Project → TARGETS → DailyWeeklyPlanner）。
- 需要选择哪个 Scheme、Build Configuration 或运行设备。
- 需要修改的具体设置项及其值；如果值尚未确认，不要猜测。
- 点击 Build / Run / Test 后应观察的位置和成功标志。
- 失败时应复制哪段错误、查看哪个 Report / Issue Navigator。

涉及 Apple Account、签名证书、Provisioning Profile、设备信任或开发者模式时，不要要求用户把密码、私钥或完整凭据贴到聊天或提交到仓库。

## 6. Suggested learning sequence

按项目实际需要逐步学习，不要求一次完成：

1. Xcode 项目结构、Target、Scheme、Build / Run。
2. Swift 基础：let / var、类型、函数、结构体、枚举、可选值。
3. SwiftUI：App、View、布局、修饰符、列表、导航和状态。
4. 状态与数据流：@State、Observation 及项目实际采用的模式。
5. 模型与本地数据：SwiftData、Repository、数据迁移。
6. 异步操作：async / await、Task、错误处理。
7. 网络与认证：HTTP、Supabase SDK、Session、RLS（开始接入前先确认契约）。
8. 测试与调试：XCTest、XCUITest、断点、日志、实体设备验收。
9. 发布基础：版本号、签名、Archive、TestFlight（进入发布阶段再学习）。

## 7. Learning record maintenance

- 每次功能开发的学习要点优先写入该功能记录或 DEVELOPMENT_LOG.md。
- 可复用的 Swift / SwiftUI / Xcode 知识再归纳到本文件。
- 具体命令、错误信息和已验证处理方法写入 COMMANDS_AND_TROUBLESHOOTING.md。
- 未验证的解释或推测必须标记为待确认，不要写成确定结论。
