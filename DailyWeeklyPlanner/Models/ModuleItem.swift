import Foundation
import SwiftData

/// Item of a workspace module (work, language, organize, results, future, memo).
/// Same fields as the Web plan shape, without period / cycleId.
@Model
final class ModuleItem {
    var id: UUID
    var moduleRaw: String
    var title: String
    var notes: String
    var referenceURL: String?
    var category: String
    var statusRaw: String
    var priority: Int
    var dueAt: Date?
    var archivedAt: Date?
    /// Completion key of the last completion (`WorkspaceModule.completionKey`); nil = not completed.
    var completionKey: String?
    var createdAt: Date
    var updatedAt: Date
    var syncState: String = "pending"

    init(
        id: UUID = UUID(),
        module: WorkspaceModule,
        title: String,
        notes: String = "",
        referenceURL: String? = nil,
        category: String,
        status: ItemStatus = .pending,
        priority: Int = 1,
        dueAt: Date? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.moduleRaw = module.rawValue
        self.title = title
        self.notes = notes
        self.referenceURL = referenceURL
        self.category = category
        self.statusRaw = status.rawValue
        self.priority = priority
        self.dueAt = dueAt
        self.createdAt = createdAt
        self.updatedAt = createdAt
    }

    var module: WorkspaceModule? { WorkspaceModule(rawValue: moduleRaw) }

    var status: ItemStatus {
        get { ItemStatus(rawValue: statusRaw) ?? .pending }
        set { statusRaw = newValue.rawValue }
    }

    var isArchived: Bool { archivedAt != nil }

    func isCompleted(on date: Date, calendar: PlannerCalendar = .current) -> Bool {
        guard let module, let completionKey else { return false }
        return completionKey == module.completionKey(itemID: id, on: date, calendar: calendar)
    }
}

/// Category list of one workspace module. Uniqueness (case-insensitive, per module) is enforced in code.
@Model
final class ModuleCategory {
    var moduleRaw: String
    var name: String
    var sortOrder: Int
    var syncState: String = "pending"

    init(module: WorkspaceModule, name: String, sortOrder: Int) {
        self.moduleRaw = module.rawValue
        self.name = name
        self.sortOrder = sortOrder
    }
}
