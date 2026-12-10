import SwiftUI

/// UserDefaults keys for app preferences (roadmap 10.2).
enum SettingsKeys {
    /// Shared with `LoginViewModel` so login and settings stay in sync.
    static let language = "app.selectedLanguage"
    static let appearance = "settings.appearance"
    static let defaultTab = "settings.defaultTab"
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var label: LocalizedStringKey {
        switch self {
        case .system: return "Follow System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// Tab shown on launch. `last` keeps the scene-restored tab.
enum DefaultTab: String, CaseIterable, Identifiable {
    case last, planner, modules, more

    var id: String { rawValue }

    var label: LocalizedStringKey {
        switch self {
        case .last: return "Last Used"
        case .planner: return "Tasks"
        case .modules: return "Modules"
        case .more: return "More"
        }
    }

    var tab: AppTab? {
        switch self {
        case .last: return nil
        case .planner: return .planner
        case .modules: return .modules
        case .more: return .more
        }
    }
}

/// Sections of the full local backup (roadmap 10.3).
/// `plan` + the six workspace modules use the Web full-backup layout; the rest are iOS extras.
enum BackupSection: String, CaseIterable, Identifiable, Hashable {
    case plan, work, language, organize, results, future, memo
    case languageStudy, aiTools, diary

    var id: String { rawValue }

    var workspaceModule: WorkspaceModule? { WorkspaceModule(rawValue: rawValue) }

    var label: String {
        switch self {
        case .plan: return "计划"
        case .languageStudy: return "语言学习"
        case .aiTools: return "AI 工作管理"
        case .diary: return "开发日记"
        default: return workspaceModule?.displayName ?? rawValue
        }
    }

    /// Web full backup `modules` keys, in Web order.
    static let webModules: [BackupSection] = [.plan, .work, .language, .organize, .results, .future, .memo]
}

enum ImportMode: String, CaseIterable, Identifiable {
    /// Upsert by id; local records missing from the file stay.
    case merge
    /// Replace only the selected sections; other sections are untouched.
    case replace

    var id: String { rawValue }

    var label: String {
        switch self {
        case .merge: return "合并（按 ID 更新，保留本机其他记录）"
        case .replace: return "覆盖所选部分"
        }
    }
}
