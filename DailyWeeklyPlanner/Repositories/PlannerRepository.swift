import Foundation

/// Input for creating or updating a scheduled plan.
struct PlanDraft: Equatable {
    var title: String = ""
    var notes: String = ""
    var period: PlanPeriod = .daily
    var category: String = PlanCategory.fallback
    var priority: Int = 1
    var hasDueAt: Bool = false
    var dueAt: Date = .now
    var referenceURL: String = ""

    init() {}

    init(plan: TaskItem) {
        title = plan.title
        notes = plan.notes
        period = plan.period ?? .daily
        category = plan.category ?? PlanCategory.fallback
        priority = plan.priority
        hasDueAt = plan.dueAt != nil
        dueAt = plan.dueAt ?? .now
        referenceURL = plan.referenceURL ?? ""
    }

    /// Trims and validates fields against the Web limits.
    func validated() throws -> PlanDraft {
        var copy = self
        copy.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.referenceURL = referenceURL.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.category = category.trimmingCharacters(in: .whitespacesAndNewlines)
        if copy.category.isEmpty { copy.category = PlanCategory.fallback }
        guard !copy.title.isEmpty else { throw PlannerError.emptyTitle }
        guard copy.title.count <= PlanLimits.title else { throw PlannerError.titleTooLong }
        guard copy.notes.count <= PlanLimits.note else { throw PlannerError.noteTooLong }
        guard PlanLimits.priorityRange.contains(priority) else { throw PlannerError.invalidPriority }
        if !copy.referenceURL.isEmpty {
            guard copy.referenceURL.count <= PlanLimits.referenceURL,
                  let url = URL(string: copy.referenceURL),
                  let scheme = url.scheme?.lowercased(),
                  scheme == "http" || scheme == "https"
            else { throw PlannerError.invalidReferenceURL }
        }
        return copy
    }
}

/// Planner data access. Views and view models depend on this protocol, not on SwiftData directly.
@MainActor
protocol PlannerRepository {
    func allPlans() throws -> [TaskItem]
    func archivedPlans() throws -> [TaskItem]
    func completedKeys(periodKeys: Set<String>) throws -> Set<String>

    @discardableResult
    func create(_ draft: PlanDraft, on date: Date) throws -> TaskItem
    func update(_ plan: TaskItem, with draft: PlanDraft, on date: Date) throws
    func toggleCompletion(of plan: TaskItem, on date: Date) throws
    func toggleLegacyCompletion(of plan: TaskItem) throws
    func archive(_ plan: TaskItem) throws
    func unarchive(_ plan: TaskItem) throws
    func delete(_ plan: TaskItem) throws
}
