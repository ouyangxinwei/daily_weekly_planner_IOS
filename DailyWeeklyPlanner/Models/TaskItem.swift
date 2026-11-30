import Foundation
import SwiftData

/// Local-first task model scaffold.
/// Remote field mapping is intentionally deferred until the Web/Supabase schema is verified.
@Model
final class TaskItem {
    var id: UUID
    var title: String
    var notes: String
    var isCompleted: Bool
    var createdAt: Date
    var updatedAt: Date

    /// Local sync marker; not a confirmed remote database column.
    var syncState: String

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        isCompleted: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        syncState: String = "pending"
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.syncState = syncState
    }
}
