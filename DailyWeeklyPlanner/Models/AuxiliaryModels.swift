import Foundation
import SwiftData

/// Development diary entry. Web stores entries only in Supabase (`planner_diary_*` RPCs);
/// iOS keeps them locally until cloud access is added (roadmap stage 12).
@Model
final class DiaryEntry {
    var id: UUID
    /// Local calendar day `yyyy-MM-dd` (Web `date`).
    var dayKey: String
    var title: String
    var categoryRaw: String
    var tags: [String]
    var durationMinutes: Int?
    var content: String
    var createdAt: Date
    var updatedAt: Date
    /// Remote id after sync; nil while local only.
    var remoteID: String?
    var syncState: String = "pending"

    init(dayKey: String, title: String, category: DiaryCategory = .other, tags: [String] = [],
         durationMinutes: Int? = nil, content: String = "") {
        self.id = UUID()
        self.dayKey = dayKey
        self.title = title
        self.categoryRaw = category.rawValue
        self.tags = tags
        self.durationMinutes = durationMinutes
        self.content = content
        self.createdAt = .now
        self.updatedAt = .now
    }

    var category: DiaryCategory {
        get { DiaryCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }
}

/// AI tool entry (Web `tools[]`, schema 2).
@Model
final class AITool {
    @Attribute(.unique) var toolID: String
    var shortName: String
    var fullName: String
    var url: String
    var primaryFunction: String
    var category: String
    var voiceSupportRaw: String
    var note: String
    /// 1–5 or nil (not rated).
    var rating: Int?
    var visible: Bool
    var clickCount: Int
    var lastClickedAt: Date?
    var createdAt: Date
    var updatedAt: Date

    init(toolID: String, shortName: String, url: String, fullName: String = "", primaryFunction: String = "",
         category: String = "其他", voiceSupport: VoiceSupport = .pending, note: String = "",
         rating: Int? = nil, visible: Bool = true, clickCount: Int = 0, lastClickedAt: Date? = nil,
         createdAt: Date = .now, updatedAt: Date = .now) {
        self.toolID = toolID
        self.shortName = shortName
        self.fullName = fullName
        self.url = url
        self.primaryFunction = primaryFunction
        self.category = category
        self.voiceSupportRaw = voiceSupport.rawValue
        self.note = note
        self.rating = rating
        self.visible = visible
        self.clickCount = clickCount
        self.lastClickedAt = lastClickedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var voiceSupport: VoiceSupport {
        get { VoiceSupport(rawValue: voiceSupportRaw) ?? .pending }
        set { voiceSupportRaw = newValue.rawValue }
    }
}

/// Ordered AI tool categories (Web `categories[]`).
@Model
final class AIToolCategory {
    @Attribute(.unique) var name: String
    var sortOrder: Int

    init(name: String, sortOrder: Int) {
        self.name = name
        self.sortOrder = sortOrder
    }
}
