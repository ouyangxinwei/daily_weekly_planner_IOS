import Foundation
import SwiftData

/// User-managed plan category. Mirrors the Web `categories` array:
/// names are trimmed, at most 30 characters, unique case-insensitively; order is user order.
@Model
final class PlannerCategory {
    @Attribute(.unique) var name: String
    var sortOrder: Int
    var createdAt: Date
    var syncState: String = "pending"

    init(name: String, sortOrder: Int, createdAt: Date = .now) {
        self.name = name
        self.sortOrder = sortOrder
        self.createdAt = createdAt
    }
}
