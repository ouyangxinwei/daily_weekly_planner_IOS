# 全局多语言、无障碍与交互完善（阶段 11，2026-12-10）

## 1. 文案盘点（11.1）

- 用脚本扫描 `DailyWeeklyPlanner/**/*.swift` 中的字符串：含中日文的字面量，以及 `Text` / `Label` / `Button` / `Section` / `navigationTitle` / `TextField` / `Picker` / `Toggle` / `LabeledContent` / `alert` / `confirmationDialog` / `accessibilityLabel` / `EmptyStateView` 参数中的英文字面量；插值按类型换成 `%lld` / `%@`。
- 共约 430 条界面文案，另加 Domain 层英文名称（周期、模块、状态、排序、错误信息）约 60 条。
- 现状：前几阶段界面混用英文（计划、工作区、分类）和中文（语言学习、日记、AI 工具、设置）。不改源码文案，统一由 String Catalog 翻译。
- 排除：登录页（`LoginStrings` 已自带中日英三语）、语言学习解析标记（`【原文】` 等，属于数据格式）、纯插值键。

## 2. String Catalog（11.2、11.3）

- 新增 `DailyWeeklyPlanner/Resources/Localizable.xcstrings`（sourceLanguage `en`），465 条，每条都有 `en`、`zh-Hans`、`ja` 三种译文；工程 `knownRegions` 增加 `zh-Hans`、`ja`。
- 中文键：`zh-Hans` = 原文；英文键：`en` = 原文。需要调换参数顺序的条目使用位置参数（如 `%2$@`、`%1$lld`）。
- 运行时字符串的处理：
  - `errorAlert`、`feedbackToast`、`EmptyStateView`、`MetadataChip`、`SubmitButton` 统一用 `LocalizedStringKey(运行时字符串)` 显示，固定提示语（如「日记已保存」、PlannerError 文案）因此能匹配目录翻译。
  - 视图中显示 Domain 名称（`label` / `displayName` / `title`）的 35 处改为 `Text(LocalizedStringKey(...))`；`navigationTitle` 的三元表达式同样包装。
  - 带数量单位的 `LabeledContent(value: "\(n) 条")` 改为 `Text("\(n) 条")`，以便使用 `%lld 条` 键。
- 语言切换：设置或登录页选择的语言写入 `app.selectedLanguage`，App 根视图设置 `\.locale`，SwiftUI `Text` 按此语言查表；跟随系统时用系统语言。
- 已知限制：
  - 插值后才生成的运行时字符串（如「已清除 3 个部分的本机数据」）无法匹配目录，按原文显示。
  - 用户自建分类名按原样显示；与默认分类同名时会被翻译（与 Web 默认分类在界面翻译的做法一致）。
  - `String(localized:)`（VoiceOver 播报）使用系统语言，不跟随应用内语言。
  - 首次在 Xcode 构建时，Xcode 会自动同步目录：键的插值类型若推断错误（`%@` / `%lld`），会显示为新增未翻译键，需要手动合并。

## 3. 日期、数字、时区和日历（11.4）

- 周期计算固定使用公历、周一为一周开始、设备当前时区（`PlannerCalendar`，与 Web 一致），不随语言改变。
- 周期键（`yyyy-MM-dd` 等）用 `en_US_POSIX`，与语言、地区无关。
- 界面日期使用 `Date.formatted(...)` / `DatePicker`，按设备「地区」格式显示；数量为整数，不做千分位。
- 备份时间戳统一 ISO 8601（带毫秒）。

## 4. 无障碍（11.5）

- 所有只有图标的按钮都有 `accessibilityLabel`（本阶段补齐开发日记筛选菜单；完成切换、显示 / 隐藏密码等标签改为可翻译）。
- 成功提示同时通过 `AccessibilityNotification.Announcement` 播报给 VoiceOver。
- Dynamic Type：除登录页图标外，没有固定字号；列表使用系统文本样式，可随字号放大换行。
- 键盘：表单使用系统 `Form` / `TextField`，硬件键盘 Tab 可在字段间移动；工具栏「保存 / 取消」使用 `confirmationAction` / `cancellationAction`，回车与 Esc 对应。

## 5. 深色 / 浅色模式（11.6）

- 只使用系统语义颜色（`.primary`、`.secondary`、`.accentColor`、`.red`、`.regularMaterial`、`.quaternary`）；唯一的 `.white` 位于登录页彩色图标背景上，两种模式下都可读。
- 设置中可选择跟随系统 / 浅色 / 深色（阶段 10）。

## 6. 尺寸与方向（11.7）

- 没有固定宽度布局（唯一固定尺寸是登录页 76×76 图标）。
- iPad 宽屏：计划页使用双栏（阶段 2），根标签在 iOS 18 可变为侧边栏；其他页面为自适应 `List` / `Form`。
- 横竖屏不锁定。

## 7. 统一交互（11.8）

- 成功提示：底部胶囊提示 + 成功触感（`sensoryFeedback(.success)`）；开启「减弱动态效果」时改为淡入淡出且停留 3 秒。
- 错误：统一 `errorAlert` + 错误触感。
- 删除：都先确认（`confirmationDialog`，破坏性按钮红色）；批量清除需二次确认或输入确认文字。
- 行操作：左滑（编辑 / 删除等）与长按菜单提供相同操作。

## 8. 验证

未执行（按当前开发策略后置）。首次 Build 后需要：在 Xcode 中打开 `Localizable.xcstrings` 检查新增 / 过期键；用 Simulator 分别以中文、英文、日文和最大字号、VoiceOver、深色模式各走一遍主要页面。
