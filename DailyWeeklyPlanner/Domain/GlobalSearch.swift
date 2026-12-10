import Foundation
import SwiftData

/// Cross-module search (Web `findGlobalSearchMatch`): plans first (period order), then the six workspace modules.
/// Matches title, notes and reference link; archived items and expired random-cycle plans are skipped.
/// Difference from Web: iOS lists every match grouped by source instead of jumping to the first one.
struct GlobalSearchResults {
    var plans: [TaskItem] = []
    var modules: [(module: WorkspaceModule, items: [ModuleItem])] = []

    var isEmpty: Bool { plans.isEmpty && modules.allSatisfy { $0.items.isEmpty } }
    var count: Int { plans.count + modules.reduce(0) { $0 + $1.items.count } }
}

@MainActor
enum GlobalSearch {
    static func matches(_ query: String, title: String, notes: String, link: String?) -> Bool {
        "\(title) \(notes) \(link ?? "")".lowercased().contains(query)
    }

    static func search(_ raw: String, in context: ModelContext, on date: Date = .now,
                       calendar: PlannerCalendar = .current) throws -> GlobalSearchResults {
        let query = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return GlobalSearchResults() }

        let periodOrder = PlanPeriod.allCases
        let plans = try context.fetch(FetchDescriptor<TaskItem>(predicate: #Predicate { $0.archivedAt == nil }))
            .filter { plan in
                if let period = plan.period, period.isRandom,
                   plan.cycleId != calendar.periodKey(period, on: date) { return false }
                return matches(query, title: plan.title, notes: plan.notes, link: plan.referenceURL)
            }
            .sorted { a, b in
                let ia = a.period.flatMap { periodOrder.firstIndex(of: $0) } ?? periodOrder.count
                let ib = b.period.flatMap { periodOrder.firstIndex(of: $0) } ?? periodOrder.count
                if ia != ib { return ia < ib }
                if a.priority != b.priority { return a.priority > b.priority }
                return a.createdAt < b.createdAt
            }

        let items = try context.fetch(FetchDescriptor<ModuleItem>(predicate: #Predicate { $0.archivedAt == nil }))
            .filter { matches(query, title: $0.title, notes: $0.notes, link: $0.referenceURL) }
        let grouped = Dictionary(grouping: items, by: \.moduleRaw)
        let modules = WorkspaceModule.allCases.compactMap { module -> (module: WorkspaceModule, items: [ModuleItem])? in
            guard let list = grouped[module.rawValue], !list.isEmpty else { return nil }
            return (module, list.sorted { $0.priority != $1.priority ? $0.priority > $1.priority : $0.createdAt < $1.createdAt })
        }
        return GlobalSearchResults(plans: plans, modules: modules)
    }
}
