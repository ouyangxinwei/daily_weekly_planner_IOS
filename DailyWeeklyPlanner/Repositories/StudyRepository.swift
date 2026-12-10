import Foundation
import SwiftData

/// Input for creating or editing a study item. Editing never changes the learning status (Web `submitItem`).
struct StudyItemDraft: Equatable {
    var title = ""
    var language = StudyLanguage.all[0]
    var type: StudyType = .vocabulary
    var unit = ""
    var level = ""
    var category = ""
    var prompt = ""
    var answer = ""
    var optionsText = ""
    var notes = ""

    init() {}

    init(item: StudyItem) {
        title = item.title
        language = item.language
        type = item.type
        unit = item.unit
        level = item.level
        category = item.category
        prompt = item.prompt
        answer = item.answer
        optionsText = item.options.joined(separator: "\n")
        notes = item.notes
    }

    var options: [String] {
        optionsText.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
}

// MARK: - Backup format (Web language-workspace V1 / V2 JSON)

enum StudyBackupError: LocalizedError {
    case tooLarge, invalidJSON, wrongModule, invalidFormat

    var errorDescription: String? {
        switch self {
        case .tooLarge: return "文件超过 5 MB，原数据未改变。"
        case .invalidJSON: return "文件不是有效的 JSON，原数据未改变。"
        case .wrongModule: return "这不是外语学习区的备份，原数据未改变。"
        case .invalidFormat: return "文件格式不正确，原数据未改变。"
        }
    }
}

/// Parsed, normalized backup ready to replace local data (Web `upgrade`).
struct StudyBackup {
    struct Item {
        var id, title, language, type, category, unit, level, prompt, answer, notes, status: String
        var options: [String]
        var lastStudiedAt: Date?
        var createdAt, updatedAt: Date
        var exam: StudyExam?
    }
    struct Record {
        var id, itemID, title, language, action, status: String
        var type: String?
        var at: Date
    }
    struct Note {
        var id, itemID, text: String
        var createdAt, updatedAt: Date
    }

    var items: [Item]
    var records: [Record]
    var notes: [Note]
    var picks: [String: String]

    private static let isoFractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
    private static let iso = ISO8601DateFormatter()

    static func date(_ value: Any?) -> Date? {
        guard let text = value as? String, !text.isEmpty else { return nil }
        return isoFractional.date(from: text) ?? iso.date(from: text)
    }

    static func string(_ date: Date?) -> Any {
        guard let date else { return NSNull() }
        return isoFractional.string(from: date)
    }

    private static func text(_ value: Any?, max: Int? = nil) -> String {
        let raw: String
        switch value {
        case let s as String: raw = s
        case let n as NSNumber: raw = n.stringValue
        default: raw = ""
        }
        guard let max else { return raw }
        return String(raw.prefix(max))
    }

    static func parse(_ data: Data) throws -> StudyBackup {
        guard data.count <= StudyLimits.importBytes else { throw StudyBackupError.tooLarge }
        guard let object = try? JSONSerialization.jsonObject(with: data) else { throw StudyBackupError.invalidJSON }
        guard let root = object as? [String: Any] else { throw StudyBackupError.invalidFormat }
        if let moduleType = root["moduleType"] as? String, moduleType != "language-workspace" {
            throw StudyBackupError.wrongModule
        }
        guard let version = root["schemaVersion"] as? Int, version == 1 || version == StudyLimits.schemaVersion,
              let rawItems = root["items"] as? [Any], let rawRecords = root["records"] as? [Any]
        else { throw StudyBackupError.invalidFormat }

        let now = Date()
        var items: [Item] = []
        for raw in rawItems {
            guard let x = raw as? [String: Any], let idValue = x["id"], !text(idValue).isEmpty else {
                throw StudyBackupError.invalidFormat
            }
            let id = text(idValue)
            let created = date(x["createdAt"]) ?? now
            let title = text(x["title"], max: StudyLimits.title)
            let language = text(x["language"], max: StudyLimits.language)
            let category = text(x["category"], max: StudyLimits.category)
            var exam: StudyExam?
            if let e = x["exam"] as? [String: Any] {
                exam = StudyExam(
                    set: e["set"] as? Int ?? 0, test: e["test"] as? Int ?? 0,
                    part: e["part"] as? Int ?? 0, number: e["number"] as? Int ?? 0,
                    groupStart: e["groupStart"] as? Int, groupEnd: e["groupEnd"] as? Int
                )
            }
            items.append(Item(
                id: id,
                title: title.isEmpty ? "未命名内容" : title,
                language: language.isEmpty ? StudyLanguage.fallback : language,
                type: StudyType(rawValue: text(x["type"]))?.rawValue ?? StudyType.other.rawValue,
                category: category.isEmpty ? "未分类" : category,
                unit: text(x["unit"], max: StudyLimits.unit).trimmingCharacters(in: .whitespaces),
                level: text(x["level"], max: StudyLimits.level).trimmingCharacters(in: .whitespaces),
                prompt: text(x["prompt"]),
                answer: text(x["answer"]),
                notes: text(x["notes"]),
                status: StudyStatus.parse(x["status"] as? String).rawValue,
                options: (x["options"] as? [Any])?.map { text($0) } ?? [],
                lastStudiedAt: date(x["lastStudiedAt"]),
                createdAt: created,
                updatedAt: date(x["updatedAt"]) ?? created,
                exam: StudyExam.normalize(exam, id: id)
            ))
        }

        let typeByItem = Dictionary(items.map { ($0.id, $0.type) }, uniquingKeysWith: { first, _ in first })
        var records: [Record] = []
        for raw in rawRecords {
            guard let r = raw as? [String: Any] else { throw StudyBackupError.invalidFormat }
            let legacyAction: StudyAction? = {
                switch r["result"] as? String {
                case "mastered": return .master
                case "mistake": return .review
                default: return nil
                }
            }()
            let action = StudyAction(rawValue: text(r["action"])) ?? legacyAction ?? .review
            let status = StudyStatus(rawValue: text(r["status"])) ?? action.resultingStatus
            let itemID = text(r["itemId"])
            let id = text(r["id"])
            records.append(Record(
                id: id.isEmpty ? UUID().uuidString.lowercased() : id,
                itemID: itemID,
                title: text(r["title"]),
                language: text(r["language"]),
                action: action.rawValue,
                status: status.rawValue,
                type: (r["type"] as? String) ?? typeByItem[itemID],
                at: date(r["at"]) ?? now
            ))
        }

        if version == 1 {
            // V1 has no lastStudiedAt: derive it from the latest record.
            var last: [String: Date] = [:]
            for record in records where (last[record.itemID] ?? .distantPast) < record.at {
                last[record.itemID] = record.at
            }
            for index in items.indices { items[index].lastStudiedAt = last[items[index].id] }
        }

        let notes: [Note] = ((root["notes"] as? [Any]) ?? []).compactMap { raw in
            guard let n = raw as? [String: Any], let itemID = n["itemId"], !text(itemID).isEmpty else { return nil }
            let created = date(n["createdAt"]) ?? now
            let id = text(n["id"])
            return Note(id: id.isEmpty ? UUID().uuidString.lowercased() : id, itemID: text(itemID),
                        text: text(n["text"], max: StudyLimits.note), createdAt: created,
                        updatedAt: date(n["updatedAt"]) ?? created)
        }

        let settings = root["settings"] as? [String: Any]
        let toeic = settings?["toeic"] as? [String: Any]
        let picks = (toeic?["picks"] as? [String: Any] ?? [:]).compactMapValues { value -> String? in
            guard let letter = value as? String, StudyText.letters.contains(letter) else { return nil }
            return letter
        }
        return StudyBackup(items: items, records: records, notes: notes, picks: picks)
    }
}

// MARK: - Repository

/// Local data of the language-learning workspace. Independent from planner and workspace modules.
@MainActor
final class StudyRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func items() throws -> [StudyItem] {
        try context.fetch(FetchDescriptor<StudyItem>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))
    }

    func records() throws -> [StudyRecord] {
        try context.fetch(FetchDescriptor<StudyRecord>(sortBy: [SortDescriptor(\.at, order: .reverse)]))
    }

    func notes(for itemID: String) throws -> [StudyNote] {
        let descriptor = FetchDescriptor<StudyNote>(
            predicate: #Predicate { $0.itemID == itemID },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        return try context.fetch(descriptor)
    }

    func noteCount() throws -> Int {
        try context.fetchCount(FetchDescriptor<StudyNote>())
    }

    @discardableResult
    func save(_ draft: StudyItemDraft, editing item: StudyItem?) throws -> StudyItem {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { throw PlannerError.emptyTitle }
        let target = item ?? StudyItem(title: title)
        target.title = String(title.prefix(StudyLimits.title))
        target.language = draft.language
        target.type = draft.type
        target.unit = String(draft.unit.trimmingCharacters(in: .whitespaces).prefix(StudyLimits.unit))
        target.level = String(draft.level.trimmingCharacters(in: .whitespaces).prefix(StudyLimits.level))
        let category = draft.category.trimmingCharacters(in: .whitespaces)
        target.category = category.isEmpty ? "未分类" : String(category.prefix(StudyLimits.category))
        target.prompt = draft.prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        target.answer = draft.answer.trimmingCharacters(in: .whitespacesAndNewlines)
        target.options = draft.options
        target.notes = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        target.updatedAt = .now
        target.syncState = "pending"
        if item == nil { context.insert(target) }
        try persist()
        return target
    }

    /// Deletes the item; its records and notes are kept (Web behaviour).
    func delete(_ item: StudyItem) throws {
        context.delete(item)
        try persist()
    }

    /// Records a study action and updates status and last-studied time (Web `act`).
    func record(_ action: StudyAction, on item: StudyItem) throws {
        let now = Date()
        item.status = action.resultingStatus
        item.lastStudiedAt = now
        item.syncState = "pending"
        context.insert(StudyRecord(item: item, action: action, at: now))
        try persist()
    }

    func pick(_ letter: String, for item: StudyItem) throws {
        guard item.exam != nil, StudyText.letters.contains(letter) else { return }
        item.pick = letter
        if item.status == .notStarted {
            try record(.start, on: item)
        } else {
            try persist()
        }
    }

    func clearPicks(_ items: [StudyItem]) throws {
        items.forEach { $0.pick = nil }
        try persist()
    }

    func addNote(_ text: String, to item: StudyItem) throws {
        let clean = try validateNote(text)
        context.insert(StudyNote(itemID: item.itemID, text: clean))
        try persist()
    }

    func updateNote(_ note: StudyNote, text: String) throws {
        note.text = try validateNote(text)
        note.updatedAt = .now
        try persist()
    }

    func deleteNote(_ note: StudyNote) throws {
        context.delete(note)
        try persist()
    }

    // MARK: Import / export

    /// Replaces all workspace data with a validated backup (Web `importBackup`).
    func replaceAll(with backup: StudyBackup) throws {
        do {
            try context.delete(model: StudyItem.self)
            try context.delete(model: StudyRecord.self)
            try context.delete(model: StudyNote.self)
            for x in backup.items {
                let item = StudyItem(
                    itemID: x.id, title: x.title, language: x.language,
                    type: StudyType(rawValue: x.type) ?? .other, category: x.category,
                    unit: x.unit, level: x.level, prompt: x.prompt, answer: x.answer,
                    options: x.options, notes: x.notes, status: StudyStatus.parse(x.status),
                    lastStudiedAt: x.lastStudiedAt, createdAt: x.createdAt, updatedAt: x.updatedAt,
                    exam: x.exam
                )
                item.pick = backup.picks[x.id]
                context.insert(item)
            }
            for r in backup.records {
                context.insert(StudyRecord(recordID: r.id, itemID: r.itemID, title: r.title, language: r.language,
                                           typeRaw: r.type, actionRaw: r.action, statusRaw: r.status, at: r.at))
            }
            for n in backup.notes {
                context.insert(StudyNote(noteID: n.id, itemID: n.itemID, text: n.text,
                                         createdAt: n.createdAt, updatedAt: n.updatedAt))
            }
            try context.save()
        } catch {
            context.rollback()
            throw PlannerError.saveFailed(error.localizedDescription)
        }
    }

    /// Web-compatible V2 backup JSON (`moduleType: language-workspace`).
    func exportJSON() throws -> Data {
        let items = try items()
        var picks: [String: String] = [:]
        let itemObjects: [[String: Any]] = items.map { x in
            if let pick = x.pick { picks[x.itemID] = pick }
            var object: [String: Any] = [
                "id": x.itemID, "title": x.title, "language": x.language, "type": x.typeRaw,
                "category": x.category, "unit": x.unit, "level": x.level, "prompt": x.prompt,
                "answer": x.answer, "options": x.options, "notes": x.notes, "status": x.statusRaw,
                "lastStudiedAt": StudyBackup.string(x.lastStudiedAt),
                "createdAt": StudyBackup.string(x.createdAt), "updatedAt": StudyBackup.string(x.updatedAt)
            ]
            if let exam = x.exam {
                var e: [String: Any] = ["set": exam.set, "test": exam.test, "part": exam.part, "number": exam.number]
                if let start = exam.groupStart { e["groupStart"] = start }
                if let end = exam.groupEnd { e["groupEnd"] = end }
                object["exam"] = e
            }
            return object
        }
        let recordObjects: [[String: Any]] = try records().reversed().map { r in
            var object: [String: Any] = [
                "id": r.recordID, "itemId": r.itemID, "title": r.title, "language": r.language,
                "action": r.actionRaw, "status": r.statusRaw, "at": StudyBackup.string(r.at)
            ]
            if let type = r.typeRaw { object["type"] = type }
            return object
        }
        let noteObjects: [[String: Any]] = try context.fetch(FetchDescriptor<StudyNote>()).map { n in
            ["id": n.noteID, "itemId": n.itemID, "text": n.text,
             "createdAt": StudyBackup.string(n.createdAt), "updatedAt": StudyBackup.string(n.updatedAt)]
        }
        let root: [String: Any] = [
            "schemaVersion": StudyLimits.schemaVersion,
            "items": itemObjects,
            "records": recordObjects,
            "notes": noteObjects,
            "settings": ["activeTab": "home", "toeic": ["picks": picks]],
            "moduleType": "language-workspace",
            "app": "daily-weekly-planner-language-workspace",
            "workspaceVersion": StudyLimits.workspaceVersion,
            "exportedAt": StudyBackup.string(.now)
        ]
        return try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys])
    }

    // MARK: Private

    private func validateNote(_ text: String) throws -> String {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { throw PlannerError.saveFailed("笔记内容不能为空。") }
        guard clean.count <= StudyLimits.note else { throw PlannerError.saveFailed("笔记不能超过 \(StudyLimits.note) 字。") }
        return clean
    }

    private func persist() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw PlannerError.saveFailed(error.localizedDescription)
        }
    }
}
