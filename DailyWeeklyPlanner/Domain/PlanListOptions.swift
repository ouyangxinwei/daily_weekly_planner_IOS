import Foundation

/// List sort modes, matching Web `sortPlans` values.
enum PlanSortMode: String, CaseIterable, Identifiable, Sendable {
    case priorityDesc = "priority-desc"
    case defaultOrder = "default"
    case title
    case createdDesc = "created-desc"
    case createdAsc = "created-asc"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .priorityDesc: return "Priority"
        case .defaultOrder: return "Default"
        case .title: return "Title"
        case .createdDesc: return "Newest first"
        case .createdAsc: return "Oldest first"
        }
    }
}

/// Category filter + search + sort, applied in the same order as Web `getPlanList`.
struct PlanListOptions: Equatable, Sendable {
    static let allCategories = "all"

    var category: String = allCategories
    var query: String = ""
    var sort: PlanSortMode = .priorityDesc

    var isFiltering: Bool { category != Self.allCategories || !normalizedQuery.isEmpty }

    var normalizedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    func matches(_ plan: TaskItem) -> Bool {
        if category != Self.allCategories && (plan.category ?? PlanCategory.fallback) != category {
            return false
        }
        let q = normalizedQuery
        guard !q.isEmpty else { return true }
        return "\(plan.title) \(plan.notes) \(plan.referenceURL ?? "")".lowercased().contains(q)
    }

    /// Stable sort. "Default" keeps creation order (Web array order); priority puts completed plans last.
    func sorted(_ plans: [TaskItem], isDone: (TaskItem) -> Bool) -> [TaskItem] {
        let base = plans.sorted { $0.createdAt < $1.createdAt }
        let indexed = Array(base.enumerated())
        let ordered: [(offset: Int, element: TaskItem)]
        switch sort {
        case .defaultOrder:
            return base
        case .priorityDesc:
            ordered = indexed.sorted { a, b in
                let doneA = isDone(a.element), doneB = isDone(b.element)
                if doneA != doneB { return !doneA }
                if a.element.priority != b.element.priority { return a.element.priority > b.element.priority }
                return a.offset < b.offset
            }
        case .title:
            ordered = indexed.sorted { a, b in
                let result = a.element.title.localizedStandardCompare(b.element.title)
                return result == .orderedSame ? a.offset < b.offset : result == .orderedAscending
            }
        case .createdDesc:
            ordered = indexed.sorted { a, b in
                a.element.createdAt == b.element.createdAt ? a.offset < b.offset : a.element.createdAt > b.element.createdAt
            }
        case .createdAsc:
            return base
        }
        return ordered.map(\.element)
    }
}

/// Category name rules, matching Web `normalizeCategories`.
enum CategoryRules {
    static let maxLength = 30

    static func validate(_ raw: String, existing: [String], replacing old: String? = nil) throws -> String {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw PlannerError.emptyCategoryName }
        guard name.count <= maxLength else { throw PlannerError.categoryNameTooLong }
        let clash = existing.contains {
            $0.caseInsensitiveCompare(name) == .orderedSame
                && $0.caseInsensitiveCompare(old ?? "") != .orderedSame
        }
        guard !clash else { throw PlannerError.duplicateCategory }
        return name
    }
}
