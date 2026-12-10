import Foundation
import SwiftData

struct DiaryDraft: Equatable {
    var date: Date = .now
    var title = ""
    var category: DiaryCategory = .other
    var tagsText = ""
    var durationText = ""
    var content = ""

    init() {}

    init(entry: DiaryEntry, calendar: PlannerCalendar = .current) {
        date = DiaryRepository.date(fromDayKey: entry.dayKey, calendar: calendar) ?? .now
        title = entry.title
        category = entry.category
        tagsText = entry.tags.joined(separator: ", ")
        durationText = entry.durationMinutes.map(String.init) ?? ""
        content = entry.content
    }
}

/// Local development diary (Web week / day / keyword + category search).
@MainActor
final class DiaryRepository {
    private let context: ModelContext
    private let calendar: PlannerCalendar

    init(context: ModelContext, calendar: PlannerCalendar = .current) {
        self.context = context
        self.calendar = calendar
    }

    static func date(fromDayKey key: String, calendar: PlannerCalendar = .current) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))
    }

    /// Entries for the given day keys, newest day first.
    func entries(dayKeys: [String]) throws -> [DiaryEntry] {
        let keys = dayKeys
        let descriptor = FetchDescriptor<DiaryEntry>(
            predicate: #Predicate { keys.contains($0.dayKey) },
            sortBy: [SortDescriptor(\.dayKey, order: .reverse), SortDescriptor(\.createdAt)]
        )
        return try context.fetch(descriptor)
    }

    /// Web `planner_diary_search`: keyword in title, content or tags; optional category.
    func search(_ keyword: String, category: DiaryCategory?) throws -> [DiaryEntry] {
        let q = keyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let all = try context.fetch(FetchDescriptor<DiaryEntry>(
            sortBy: [SortDescriptor(\.dayKey, order: .reverse), SortDescriptor(\.createdAt)]
        ))
        return all.filter { entry in
            (category == nil || entry.category == category)
                && (q.isEmpty || "\(entry.title) \(entry.content) \(entry.tags.joined(separator: " "))"
                    .lowercased().contains(q))
        }
    }

    @discardableResult
    func save(_ draft: DiaryDraft, editing entry: DiaryEntry?) throws -> DiaryEntry {
        let valid = try DiaryRules.validate(title: draft.title, duration: draft.durationText)
        let target = entry ?? DiaryEntry(dayKey: "", title: valid.title)
        target.dayKey = calendar.dayKey(draft.date)
        target.title = valid.title
        target.category = draft.category
        target.tags = DiaryRules.tags(from: draft.tagsText)
        target.durationMinutes = valid.duration
        target.content = draft.content
        target.updatedAt = .now
        target.syncState = "pending"
        if entry == nil { context.insert(target) }
        try persist()
        return target
    }

    func delete(_ entry: DiaryEntry) throws {
        context.delete(entry)
        try persist()
    }

    private func persist() throws {
        do { try context.save() } catch {
            context.rollback()
            throw PlannerError.saveFailed(error.localizedDescription)
        }
    }
}

// MARK: - AI tools

struct AIToolDraft: Equatable {
    var shortName = ""
    var fullName = ""
    var url = ""
    var primaryFunction = ""
    var category = AIToolDefaults.categories.last!
    var voiceSupport: VoiceSupport = .pending
    var note = ""
    var rating: Int?

    init() {}

    init(tool: AITool) {
        shortName = tool.shortName
        fullName = tool.fullName
        url = tool.url
        primaryFunction = tool.primaryFunction
        category = tool.category
        voiceSupport = tool.voiceSupport
        note = tool.note
        rating = tool.rating
    }
}

/// Result of parsing an AI tool backup (merge preview).
struct AIToolImport {
    var categories: [String]
    var tools: [[String: Any]]
    var newCount: Int
    var updatedCount: Int
}

@MainActor
final class AIToolRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    /// Tools, seeding the Web defaults on first use.
    func tools() throws -> [AITool] {
        let tools = try context.fetch(FetchDescriptor<AITool>())
        if tools.isEmpty && (try context.fetchCount(FetchDescriptor<AIToolCategory>())) == 0 {
            try seed()
            return try context.fetch(FetchDescriptor<AITool>())
        }
        return tools
    }

    func categories() throws -> [String] {
        try context.fetch(FetchDescriptor<AIToolCategory>(sortBy: [SortDescriptor(\.sortOrder)])).map(\.name)
    }

    func save(_ draft: AIToolDraft, editing tool: AITool?) throws {
        let name = draft.shortName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw AuxiliaryError.message("请输入工具名称。") }
        guard let url = Self.normalizedURL(draft.url) else { throw AuxiliaryError.message("请输入有效的 http(s) 网址。") }
        if let rating = draft.rating, !(1...5).contains(rating) { throw PlannerError.invalidPriority }
        let target = tool ?? AITool(toolID: UUID().uuidString.lowercased(), shortName: name, url: url)
        target.shortName = name
        target.fullName = draft.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        target.url = url
        target.primaryFunction = draft.primaryFunction.trimmingCharacters(in: .whitespacesAndNewlines)
        target.category = draft.category
        target.voiceSupport = draft.voiceSupport
        target.note = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        target.rating = draft.rating
        target.updatedAt = .now
        if tool == nil { context.insert(target) }
        try persist()
    }

    func setVisible(_ tool: AITool, _ visible: Bool) throws {
        tool.visible = visible
        tool.updatedAt = .now
        try persist()
    }

    func recordClick(_ tool: AITool) throws {
        tool.clickCount += 1
        tool.lastClickedAt = .now
        try persist()
    }

    func delete(_ tool: AITool) throws {
        context.delete(tool)
        try persist()
    }

    func addCategory(_ name: String) throws {
        let existing = try categories()
        let clean = try CategoryRules.validate(name, existing: existing)
        context.insert(AIToolCategory(name: clean, sortOrder: existing.count))
        try persist()
    }

    // MARK: Backup (Web `planner-ai-work-management-backup` v1 wrapping schema 1/2 data)

    func parseBackup(_ data: Data) throws -> AIToolImport {
        guard data.count <= 5 * 1024 * 1024 else { throw AuxiliaryError.message("文件超过 5 MB。") }
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AuxiliaryError.message("文件不是有效的 JSON。")
        }
        let payload = (object["format"] as? String == AIToolDefaults.backupFormat ? object["data"] : object) as? [String: Any]
        guard let payload,
              let version = payload["schemaVersion"] as? Int, version == 1 || version == AIToolDefaults.schemaVersion,
              let categories = payload["categories"] as? [Any],
              let tools = payload["tools"] as? [[String: Any]],
              tools.allSatisfy({ $0["id"] is String && $0["shortName"] is String && $0["url"] is String })
        else { throw AuxiliaryError.message("不是有效的 AI 工具备份。") }
        if version == AIToolDefaults.schemaVersion {
            for tool in tools {
                guard tool.keys.contains("rating") else { throw AuxiliaryError.message("评分格式不正确。") }
                if let rating = tool["rating"] as? Int, !(1...5).contains(rating) {
                    throw AuxiliaryError.message("评分格式不正确。")
                }
            }
        }
        let existingIDs = Set(try self.tools().map(\.toolID))
        let newCount = tools.filter { !existingIDs.contains($0["id"] as? String ?? "") }.count
        return AIToolImport(categories: categories.compactMap { $0 as? String }, tools: tools,
                            newCount: newCount, updatedCount: tools.count - newCount)
    }

    /// Merge by id: local tools not in the file stay; same id is replaced by the file (Web behaviour).
    func merge(_ incoming: AIToolImport) throws {
        var names = try categories()
        for name in incoming.categories where !names.contains(name) {
            context.insert(AIToolCategory(name: name, sortOrder: names.count))
            names.append(name)
        }
        let existing = Dictionary(try tools().map { ($0.toolID, $0) }, uniquingKeysWith: { first, _ in first })
        for raw in incoming.tools {
            guard let id = raw["id"] as? String else { continue }
            let tool = existing[id] ?? {
                let created = AITool(toolID: id, shortName: "", url: "")
                context.insert(created)
                return created
            }()
            tool.shortName = raw["shortName"] as? String ?? tool.shortName
            tool.fullName = raw["fullName"] as? String ?? ""
            tool.url = raw["url"] as? String ?? tool.url
            tool.primaryFunction = raw["primaryFunction"] as? String ?? ""
            tool.category = raw["category"] as? String ?? "其他"
            tool.voiceSupport = VoiceSupport(rawValue: raw["voiceSupport"] as? String ?? "") ?? .pending
            tool.note = raw["note"] as? String ?? ""
            let rating = raw["rating"] as? Int
            tool.rating = rating.flatMap { (1...5).contains($0) ? $0 : nil }
            tool.visible = raw["visible"] as? Bool ?? true
            tool.clickCount = raw["clickCount"] as? Int ?? 0
            tool.lastClickedAt = StudyBackup.date(raw["lastClickedAt"])
            tool.createdAt = StudyBackup.date(raw["createdAt"]) ?? tool.createdAt
            tool.updatedAt = StudyBackup.date(raw["updatedAt"]) ?? .now
        }
        try persist()
    }

    func exportJSON() throws -> Data {
        let tools: [[String: Any]] = try tools().map { t in
            [
                "id": t.toolID, "shortName": t.shortName, "fullName": t.fullName, "url": t.url,
                "primaryFunction": t.primaryFunction, "category": t.category, "voiceSupport": t.voiceSupportRaw,
                "note": t.note, "rating": t.rating.map { $0 as Any } ?? NSNull(), "visible": t.visible,
                "clickCount": t.clickCount, "lastClickedAt": StudyBackup.string(t.lastClickedAt),
                "createdAt": StudyBackup.string(t.createdAt), "updatedAt": StudyBackup.string(t.updatedAt)
            ]
        }
        let backup: [String: Any] = [
            "format": AIToolDefaults.backupFormat,
            "formatVersion": 1,
            "exportedAt": StudyBackup.string(.now),
            "data": [
                "schemaVersion": AIToolDefaults.schemaVersion,
                "updatedAt": StudyBackup.string(.now),
                "categories": try categories(),
                "tools": tools
            ]
        ]
        return try JSONSerialization.data(withJSONObject: backup, options: [.prettyPrinted, .sortedKeys])
    }

    // MARK: Private

    static func normalizedURL(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https", url.host != nil else { return nil }
        return url.absoluteString
    }

    private func seed() throws {
        for (index, name) in AIToolDefaults.categories.enumerated() {
            context.insert(AIToolCategory(name: name, sortOrder: index))
        }
        for seed in AIToolDefaults.seeds {
            context.insert(AITool(toolID: seed.id, shortName: seed.name, url: seed.url))
        }
        try persist()
    }

    private func persist() throws {
        do { try context.save() } catch {
            context.rollback()
            throw PlannerError.saveFailed(error.localizedDescription)
        }
    }
}
