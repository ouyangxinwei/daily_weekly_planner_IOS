# 主导航与通用 UI（阶段 5，2026-12-10）

## 1. 现有入口盘点（5.1）

| 入口 | 位置 | 说明 |
|---|---|---|
| 登录 | `LoginView` | 开发模式免验证进入；登录后显示 `MainTabView` |
| Tasks（计划） | Tab 1 → `PlannerHomeView` | Today / Week / Month / Year、搜索、筛选、排序、编辑表单 |
| Modules（工作区） | Tab 2 → `ModulesView` | 工作、外语、整理、成绩、未来、备忘、开发日记；阶段 6～9 前为说明页 |
| More | Tab 3 → `MoreView` | 归档计划、分类管理 |
| 遗留 | `TaskListView`、`PlaceholderView` | 未被引用，保留 |

## 2. iPhone / iPad 导航呈现（5.2、5.8）

- iPhone：底部 TabView（Tasks / Modules / More）；各 Tab 内使用 `NavigationStack`。
- iPad：同一 TabView；iOS 18+ 使用 `.sidebarAdaptable`（可切换为侧边栏），iOS 17 为标准 Tab。Tasks 在 regular 宽度内部使用 `NavigationSplitView` 双栏（列表 + 详情），compact 宽度（分屏 / Slide Over）回退单栏。
- 不在 Tab 之外再嵌套顶层 SplitView，避免双层侧栏。
- 选中的 Tab 用 `@SceneStorage` 记住（每个窗口独立）。

## 3. 导航路径与返回行为（5.6）

| 路径 | 方式 | 返回 |
|---|---|---|
| Tasks → 新建 / 编辑计划 | Sheet | Cancel 或下滑关闭；保存成功自动关闭；失败时表单内显示错误、保留输入 |
| Tasks（iPad）→ 计划详情 | 双栏右侧 | 选择其他计划切换；归档 / 删除后清空选择 |
| Tasks → 删除 | 确认对话框 | 取消不做任何修改 |
| Modules → 模块 | Push（`navigationDestination`） | 系统返回按钮回到模块列表 |
| More → 归档计划 / 分类 | Push | 系统返回按钮 |
| 分类 → 重命名 | Alert（文本框） | Cancel |
| 分类 → 删除 | Sheet（选择移动目标） | Cancel |

## 4. 通用组件（5.3～5.5、5.7）——`Views/Components/CommonUI.swift`

| 组件 | 用途 |
|---|---|
| `.errorAlert(_:)` | 统一错误提示；挂在根 `MainTabView`，各页面不再重复 alert |
| `.deletePlanConfirmation(_:onConfirm:)` | 统一删除计划确认（Tasks、归档列表） |
| `.feedbackToast(_:)` | 成功反馈（底部胶囊 + 触感），2 秒自动消失；由 `PlannerViewModel.feedbackMessage` 驱动 |
| `EmptyStateView` | 统一空状态（标题、图标、说明、可选按钮） |
| `MetadataChip` | 计划行元数据标签（逾期为红色） |
| `SubmitButton` | 提交中显示进度并阻止重复点击 |
| `Binding(isPresent:)` | 可选值 ↔ 弹窗显示状态 |

样式原则：使用系统原生 Form / List / Toolbar / ContentUnavailableView 与系统字体、颜色，不建立自定义主题。

## 5. 已知限制

- 根错误提示无法显示在已打开的 Sheet 之上：计划编辑表单改为表单内显示保存错误；分类删除 Sheet 的失败提示会在 Sheet 关闭后出现。
- 退出登录入口尚未提供（阶段 12 接入 Supabase 认证时统一处理）。
