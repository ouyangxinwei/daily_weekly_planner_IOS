import Foundation
import SwiftData

struct ModuleItemDraft: Equatable {
    var title = ""
    var notes = ""
    var category = ""
    var status: ItemStatus = .pending
    var priority = 1
    var hasDueAt = false
    var dueAt: Date = .now
    var referenceURL = ""

    init(category: String = "") {
        self.category = category
    }

    init(item: ModuleItem) {
        title = item.title
        notes = item.notes
        category = item.category
        status = item.status
        priority = item.priority
        hasDueAt = item.dueAt != nil
        dueAt = item.dueAt ?? .now
        referenceURL = item.referenceURL ?? ""
    }

    /// Same limits as plans (Web `normalizePlan`).
    func validated() throws -> ModuleItemDraft {
        var plan = PlanDraft()
        plan.title = title
        plan.notes = notes
        plan.category = category
        plan.priority = priority
        plan.referenceURL = referenceURL
        let clean = try plan.validated()
        var copy = self
        copy.title = clean.title
        copy.notes = clean.notes
        copy.category = clean.category
        copy.referenceURL = clean.referenceURL
        return copy
    }
}

/// Data access for one workspace module. Modules never read or write each other's data.
@MainActor
protocol ModuleRepository {
    var module: WorkspaceModule { get }
    func items(archived: Bool) throws -> [ModuleItem]
    func itemCount() throws -> Int
    @discardableResult func create(_ draft: ModuleItemDraft) throws -> ModuleItem
    func update(_ item: ModuleItem, with draft: ModuleItemDraft) throws
    func toggleCompletion(of item: ModuleItem, on date: Date) throws
    func archive(_ item: ModuleItem) throws
    func unarchive(_ item: ModuleItem) throws
    func delete(_ item: ModuleItem) throws
    func clearCompleted(on date: Date) throws -> Int

    func categories() throws -> [String]
    func addCategory(_ name: String) throws
    func renameCategory(_ old: String, to new: String) throws
    func deleteCategory(_ name: String, movingItemsTo target: String) throws
    func moveCategory(fromOffsets: IndexSet, toOffset: Int) throws
    func itemCount(inCategory name: String) throws -> Int
}

@MainActor
final class SwiftDataModuleRepository: ModuleRepository {
    let module: WorkspaceModule
    private let context: ModelContext
    private let calendar: PlannerCalendar

    init(module: WorkspaceModule, context: ModelContext, calendar: PlannerCalendar = .current) {
        self.module = module
        self.context = context
        self.calendar = calendar
    }

    // MARK: - Items

    func items(archived: Bool) throws -> [ModuleItem] {
        let raw = module.rawValue
        let descriptor = FetchDescriptor<ModuleItem>(
            predicate: #Predicate { $0.moduleRaw == raw },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        return try context.fetch(descriptor).filter { $0.isArchived == archived }
    }

    func itemCount() throws -> Int {
        try items(archived: false).count
    }

    @discardableResult
    func create(_ draft: ModuleItemDraft) throws -> ModuleItem {
        let clean = try draft.validated()
        let item = ModuleItem(module: module, title: clean.title, category: clean.category)
        apply(clean, to: item)
        context.insert(item)
        try save()
        return item
    }

    func update(_ item: ModuleItem, with draft: ModuleItemDraft) throws {
        apply(try draft.validated(), to: item)
        try save()
    }

    /// Completing also sets status Done; un-completing a Done item returns it to To do.
    func toggleCompletion(of item: ModuleItem, on date: Date) throws {
        if item.isCompleted(on: date, calendar: calendar) {
            item.completionKey = nil
            if item.status == .done { item.status = .pending }
        } else {
            item.completionKey = module.completionKey(itemID: item.id, on: date, calendar: calendar)
            item.status = .done
        }
        touch(item)
        try save()
    }

    func archive(_ item: ModuleItem) throws {
        item.archivedAt = .now
        touch(item)
        try save()
    }

    func unarchive(_ item: ModuleItem) throws {
        item.archivedAt = nil
        touch(item)
        try save()
    }

    func delete(_ item: ModuleItem) throws {
        context.delete(item)
        try save()
    }

    /// Web "clear completed": removes completed, unarchived items of this module.
    func clearCompleted(on date: Date) throws -> Int {
        let done = try items(archived: false).filter { $0.isCompleted(on: date, calendar: calendar) }
        done.forEach(context.delete)
        try save()
        return done.count
    }

    // MARK: - Categories

    func categories() throws -> [String] {
        try categoryRecords().map(\.name)
    }

    func addCategory(_ name: String) throws {
        let records = try categoryRecords()
        let clean = try CategoryRules.validate(name, existing: records.map(\.name))
        context.insert(ModuleCategory(module: module, name: clean, sortOrder: (records.last?.sortOrder ?? -1) + 1))
        try save()
    }

    func renameCategory(_ old: String, to new: String) throws {
        let records = try categoryRecords()
        guard let record = records.first(where: { $0.name == old }) else { throw PlannerError.categoryNotFound }
        let clean = try CategoryRules.validate(new, existing: records.map(\.name), replacing: old)
        guard clean != old else { return }
        record.name = clean
        record.syncState = "pending"
        for item in try allItems() where item.category == old {
            item.category = clean
            touch(item)
        }
        try save()
    }

    func deleteCategory(_ name: String, movingItemsTo target: String) throws {
        let records = try categoryRecords()
        guard records.count > 1 else { throw PlannerError.lastCategory }
        guard let record = records.first(where: { $0.name == name }),
              target != name,
              records.contains(where: { $0.name == target })
        else { throw PlannerError.categoryNotFound }
        for item in try allItems() where item.category == name {
            item.category = target
            touch(item)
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

    func itemCount(inCategory name: String) throws -> Int {
        try allItems().filter { $0.category == name }.count
    }

    // MARK: - Private

    private func allItems() throws -> [ModuleItem] {
        let raw = module.rawValue
        return try context.fetch(FetchDescriptor<ModuleItem>(predicate: #Predicate { $0.moduleRaw == raw }))
    }

    private func categoryRecords() throws -> [ModuleCategory] {
        let raw = module.rawValue
        let descriptor = FetchDescriptor<ModuleCategory>(
            predicate: #Predicate { $0.moduleRaw == raw },
            sortBy: [SortDescriptor(\.sortOrder)]
        )
        let records = try context.fetch(descriptor)
        guard records.isEmpty else { return records }
        let seeded = module.defaultCategories.enumerated().map {
            ModuleCategory(module: module, name: $0.element, sortOrder: $0.offset)
        }
        seeded.forEach(context.insert)
        try save()
        return seeded
    }

    private func apply(_ draft: ModuleItemDraft, to item: ModuleItem) {
        item.title = draft.title
        item.notes = draft.notes
        item.category = draft.category
        item.priority = draft.priority
        item.dueAt = draft.hasDueAt ? draft.dueAt : nil
        item.referenceURL = draft.referenceURL.isEmpty ? nil : draft.referenceURL
        if item.status != draft.status {
            item.status = draft.status
            // Status Done ⇔ completed (Web memo transfer treats status 已完成 as completed).
            if draft.status == .done {
                item.completionKey = module.completionKey(itemID: item.id, on: .now, calendar: calendar)
            } else {
                item.completionKey = nil
            }
        }
        touch(item)
    }

    private func touch(_ item: ModuleItem) {
        item.updatedAt = .now
        item.syncState = "pending"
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
