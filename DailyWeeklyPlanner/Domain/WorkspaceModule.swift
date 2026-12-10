import Foundation

/// Workspace modules that share the Web plan shape (planner-domain.js `MODULE_CATEGORIES`).
/// Each module has its own items, categories and completions (Web: separate LocalStorage keys).
enum WorkspaceModule: String, CaseIterable, Identifiable, Hashable, Sendable {
    case work
    case language
    case organize
    case results
    case future
    case memo

    var id: String { rawValue }

    var title: String {
        switch self {
        case .work: return "Work"
        case .language: return "Language Tasks"
        case .organize: return "Organize"
        case .results: return "Results"
        case .future: return "Future"
        case .memo: return "Memo"
        }
    }

    var systemImage: String {
        switch self {
        case .work: return "briefcase"
        case .language: return "character.book.closed"
        case .organize: return "tray.full"
        case .results: return "rosette"
        case .future: return "sparkles"
        case .memo: return "note.text"
        }
    }

    var subtitle: String {
        switch self {
        case .work: return "Work items, meetings and records"
        case .language: return "Language study tasks"
        case .organize: return "Books, devices, apps and sites to sort out"
        case .results: return "Exam scores, certificates and achievements"
        case .future: return "Short, mid and long-term goals"
        case .memo: return "Quick notes to sort later"
        }
    }

    /// Web `*_DEFAULT_CATEGORIES`.
    var defaultCategories: [String] {
        switch self {
        case .work: return ["待处理", "进行中", "已完成", "工作记录", "会议", "其他"]
        case .language: return ["英语", "德语", "俄语", "日语", "其他"]
        case .organize: return ["书籍", "电子产品", "软件/APP", "网站", "其他"]
        case .results: return ["考试成绩", "资格证书", "学习成果", "其他"]
        case .future: return ["短期目标", "中期目标", "长期目标", "人生愿望", "其他"]
        case .memo: return ["待整理", "工作", "外语学习", "整理", "成绩", "未来", "计划", "其他"]
        }
    }

    /// Web LocalStorage key of the module (reference for later import / sync mapping).
    var webStorageKey: String {
        switch self {
        case .work: return "personal-work:v1"
        case .language: return "personal-language:v1"
        case .organize: return "personal-organizer:v1"
        case .results: return "personal-results:v1"
        case .future: return "personal-future:v1"
        case .memo: return "personal-memo:v1"
        }
    }

    /// Web `completionKey`: organize keeps the daily period key (completion resets each day);
    /// other modules use `id|module` (completion is permanent).
    func completionKey(itemID: UUID, on date: Date, calendar: PlannerCalendar = .current) -> String {
        let id = itemID.uuidString.lowercased()
        switch self {
        case .organize:
            return "\(id)|\(PlanPeriod.daily.rawValue)|\(calendar.periodKey(.daily, on: date))"
        default:
            return "\(id)|\(rawValue)"
        }
    }
}

/// Web plan `status`.
enum ItemStatus: String, CaseIterable, Identifiable, Sendable {
    case pending = "待处理"
    case inProgress = "进行中"
    case done = "已完成"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .pending: return "To do"
        case .inProgress: return "In progress"
        case .done: return "Done"
        }
    }
}
