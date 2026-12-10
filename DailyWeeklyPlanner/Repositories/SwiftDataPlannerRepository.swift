import Foundation
import SwiftData

@MainActor
final class SwiftDataPlannerRepository: PlannerRepository {
    private let context: ModelContext
    private let calendar: PlannerCalendar

    init(context: ModelContext, calendar: PlannerCalendar = .current) {
        self.context = context
        self.calendar = calendar
    }

    func allPlans() throws -> [TaskItem] {
        let descriptor = FetchDescriptor<TaskItem>(
            predicate: #Predicate { $0.archivedAt == nil },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func archivedPlans() throws -> [TaskItem] {
        let descriptor = FetchDescriptor<TaskItem>(
            predicate: #Predicate { $0.archivedAt != nil },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func completedKeys(periodKeys: Set<String>) throws -> Set<String> {
        let keys = Array(periodKeys)
        let descriptor = FetchDescriptor<PlanCompletion>(
            predicate: #Predicate { keys.contains($0.periodKey) }
        )
        return Set(try context.fetch(descriptor).map(\.key))
    }

    @discardableResult
    func create(_ draft: PlanDraft, on date: Date) throws -> TaskItem {
        let clean = try draft.validated()
        let plan = TaskItem(title: clean.title, notes: clean.notes)
        apply(clean, to: plan, on: date, isNew: true)
        context.insert(plan)
        try save()
        return plan
    }

    func update(_ plan: TaskItem, with draft: PlanDraft, on date: Date) throws {
        let clean = try draft.validated()
        apply(clean, to: plan, on: date, isNew: false)
        try save()
    }

    func toggleCompletion(of plan: TaskItem, on date: Date) throws {
        guard let period = plan.period else {
            try toggleLegacyCompletion(of: plan)
            return
        }
        let periodKey = calendar.periodKey(period, on: date)
        let key = PlannerCalendar.completionKey(planID: plan.id, period: period, periodKey: periodKey)
        let descriptor = FetchDescriptor<PlanCompletion>(predicate: #Predicate { $0.key == key })
        if let existing = try context.fetch(descriptor).first {
            context.delete(existing)
        } else {
            context.insert(PlanCompletion(planID: plan.id, period: period, periodKey: periodKey))
        }
        try save()
    }

    func toggleLegacyCompletion(of plan: TaskItem) throws {
        plan.isCompleted.toggle()
        touch(plan)
        try save()
    }

    func archive(_ plan: TaskItem) throws {
        plan.archivedAt = .now
        touch(plan)
        try save()
    }

    func unarchive(_ plan: TaskItem) throws {
        plan.archivedAt = nil
        touch(plan)
        try save()
    }

    /// Hard delete (v1 has no trash). Completion records of the plan are removed too.
    func delete(_ plan: TaskItem) throws {
        let planID = plan.id
        let descriptor = FetchDescriptor<PlanCompletion>(predicate: #Predicate { $0.planID == planID })
        for completion in try context.fetch(descriptor) {
            context.delete(completion)
        }
        context.delete(plan)
        try save()
    }

    // MARK: - Categories

    func categories() throws -> [String] {
        try categoryRecords().map(\.name)
    }

    func addCategory(_ name: String) throws {
        let records = try categoryRecords()
        let clean = try CategoryRules.validate(name, existing: records.map(\.name))
        context.insert(PlannerCategory(name: clean, sortOrder: (records.last?.sortOrder ?? -1) + 1))
        try save()
    }

    func renameCategory(_ old: String, to new: String) throws {
        let records = try categoryRecords()
        guard let record = records.first(where: { $0.name == old }) else { throw PlannerError.categoryNotFound }
        let clean = try CategoryRules.validate(new, existing: records.map(\.name), replacing: old)
        guard clean != old else { return }
        record.name = clean
        record.syncState = "pending"
        for plan in try plans(inCategory: old) {
            plan.category = clean
            touch(plan)
        }
        try save()
    }

    func deleteCategory(_ name: String, movingPlansTo target: String) throws {
        let records = try categoryRecords()
        guard records.count > 1 else { throw PlannerError.lastCategory }
        guard let record = records.first(where: { $0.name == name }),
              target != name,
              records.contains(where: { $0.name == target })
        else { throw PlannerError.categoryNotFound }
        for plan in try plans(inCategory: name) {
            plan.category = target
            touch(plan)
        }
        context.delete(record)
        try save()
    }

    func moveCategory(fromOffsets: IndexSet, toOffset: Int) throws {
        var records = try categoryRecords()
        records.move(fromOffsets: fromOffsets, toOffset: toOffset)
        for (index, record) in records.enumerated() where record.sortOrder != index {
            record.sortOrder = index
            record.syncState = "pending"
        }
        try save()
    }

    func planCount(inCategory name: String) throws -> Int {
        try plans(inCategory: name).count
    }

    private func categoryRecords() throws -> [PlannerCategory] {
        let descriptor = FetchDescriptor<PlannerCategory>(sortBy: [SortDescriptor(\.sortOrder)])
        let records = try context.fetch(descriptor)
        guard records.isEmpty else { return records }
        // First use: seed the Web defaults plus any category already used by plans.
        var names = PlanCategory.defaults
        for plan in try context.fetch(FetchDescriptor<TaskItem>()) {
            if let used = plan.category, !names.contains(where: { $0.caseInsensitiveCompare(used) == .orderedSame }) {
                names.append(used)
            }
        }
        let seeded = names.enumerated().map { PlannerCategory(name: $0.element, sortOrder: $0.offset) }
        seeded.forEach(context.insert)
        try save()
        return seeded
    }

    /// Plans whose category is `name`. Plans without a category count as the fallback category.
    private func plans(inCategory name: String) throws -> [TaskItem] {
        try context.fetch(FetchDescriptor<TaskItem>()).filter {
            ($0.category ?? PlanCategory.fallback) == name && $0.isScheduled
        }
    }

    // MARK: - Private

    private func apply(_ draft: PlanDraft, to plan: TaskItem, on date: Date, isNew: Bool) {
        let periodChanged = plan.period != draft.period
        plan.title = draft.title
        plan.notes = draft.notes
        plan.period = draft.period
        plan.category = draft.category
        plan.priority = draft.priority
        plan.dueAt = draft.hasDueAt ? draft.dueAt : nil
        plan.referenceURL = draft.referenceURL.isEmpty ? nil : draft.referenceURL
        if draft.period.isRandom {
            // Random plans belong to the period they are created (or moved) in.
            if isNew || periodChanged || plan.cycleId == nil {
                plan.cycleId = calendar.periodKey(draft.period, on: date)
            }
        } else {
            plan.cycleId = nil
        }
        touch(plan)
    }

    private func touch(_ plan: TaskItem) {
        plan.updatedAt = .now
        plan.syncState = "pending"
    }

    private func save() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw PlannerError.saveFailed(error.localizedDescription)
        }
    }
}
