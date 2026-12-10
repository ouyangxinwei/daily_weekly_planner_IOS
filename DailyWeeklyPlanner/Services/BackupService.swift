import Foundation
import SwiftData
import CryptoKit
import UserNotifications

/// One section of an import preview (roadmap 10.5).
struct BackupSectionPreview: Identifiable {
    let section: BackupSection
    /// Records in the file.
    var recordCount: Int
    /// Records in the file whose id already exists on this device.
    var conflictCount: Int
    /// Records of this section currently on this device.
    var localCount: Int

    var id: BackupSection { section }
}

/// Parsed backup waiting for user confirmation.
struct BackupPreview {
    var source: String
    var appVersion: String?
    var exportedAt: Date?
    var sections: [BackupSectionPreview]
    fileprivate var modules: [String: [String: Any]]
    fileprivate var extras: [String: Any]
}

/// Full local backup, restore and data clearing (roadmap 10.3–10.8).
///
/// Format: the Web full backup (`app: manman-planner`, `backupType: full`, `backupVersion: 1`,
/// `modules.{plan, work, language, organize, results, future, memo}` with module `schemaVersion: 1`)
/// plus an iOS-only `ios` object holding language study, AI tools and diary data.
/// Web ignores `ios`; iOS also accepts Web single-module backups.
@MainActor
final class BackupService {
    static let maxBytes = 20 * 1024 * 1024
    static let maxRecordsPerSection = 5000
    static let appIdentifier = "manman-planner"

    static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }

    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: Export (10.3, 10.4)

    func exportJSON() throws -> Data {
        let exportedAt = StudyBackup.string(.now)
        var modules: [String: Any] = ["plan": try exportPlans(exportedAt: exportedAt)]
        for module in WorkspaceModule.allCases {
            modules[module.rawValue] = try exportModule(module, exportedAt: exportedAt)
        }
        let ios: [String: Any] = [
            "backupVersion": 1,
            "languageStudy": try Self.object(StudyRepository(context: context).exportJSON()),
            "aiTools": try Self.object(AIToolRepository(context: context).exportJSON()),
            "diary": try exportDiary()
        ]
        let backup: [String: Any] = [
            "app": Self.appIdentifier,
            "backupType": "full",
            "backupVersion": 1,
            "appVersion": Self.appVersion,
            "platform": "ios",
            "exportedAt": exportedAt,
            "modules": modules,
            "ios": ios
        ]
        return try JSONSerialization.data(withJSONObject: backup, options: [.prettyPrinted, .sortedKeys])
    }

    static var exportFileName: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        return "manman_planner_full_backup_\(formatter.string(from: .now))"
    }

    private func exportPlans(exportedAt: Any) throws -> [String: Any] {
        let categories = try context.fetch(FetchDescriptor<PlannerCategory>(sortBy: [SortDescriptor(\.sortOrder)])).map(\.name)
        let plans: [[String: Any]] = try context.fetch(FetchDescriptor<TaskItem>()).map { plan in
            var row: [String: Any] = [
                "id": plan.id.uuidString.lowercased(),
                "title": plan.title,
                "note": plan.notes,
                "referenceUrl": plan.referenceURL ?? "",
                "period": plan.periodRaw ?? PlanPeriod.daily.rawValue,
                "category": plan.category ?? categories.first ?? "未分类",
                "status": plan.isCompleted ? ItemStatus.done.rawValue : ItemStatus.pending.rawValue,
                "priority": plan.priority,
                "dueAt": plan.dueAt.map { StudyBackup.string($0) } ?? "",
                "notifiedFor": "",
                "createdAt": StudyBackup.string(plan.createdAt),
                "updatedAt": StudyBackup.string(plan.updatedAt),
                "archivedAt": plan.archivedAt.map { StudyBackup.string($0) } ?? ""
            ]
            if let cycleId = plan.cycleId { row["cycleId"] = cycleId }
            // Legacy iOS tasks without a period; Web drops this flag and treats them as daily.
            if plan.periodRaw == nil { row["iosUnscheduled"] = true }
            return row
        }
        let completions = Dictionary(
            try context.fetch(FetchDescriptor<PlanCompletion>()).map { ($0.key, true) },
            uniquingKeysWith: { first, _ in first }
        )
        return [
            "schemaVersion": 1, "moduleType": "plan", "appVersion": Self.appVersion, "exportedAt": exportedAt,
            "categories": categories, "plans": plans, "completions": completions, "trash": [Any]()
        ]
    }

    private func exportModule(_ module: WorkspaceModule, exportedAt: Any) throws -> [String: Any] {
        let raw = module.rawValue
        let categories = try context.fetch(FetchDescriptor<ModuleCategory>(
            predicate: #Predicate { $0.moduleRaw == raw }, sortBy: [SortDescriptor(\.sortOrder)]
        )).map(\.name)
        let items = try context.fetch(FetchDescriptor<ModuleItem>(predicate: #Predicate { $0.moduleRaw == raw }))
        var completions: [String: Bool] = [:]
        let plans: [[String: Any]] = items.map { item in
            if let key = item.completionKey { completions[key] = true }
            return [
                "id": item.id.uuidString.lowercased(),
                "title": item.title,
                "note": item.notes,
                "referenceUrl": item.referenceURL ?? "",
                "period": PlanPeriod.daily.rawValue,
                "category": item.category,
                "status": item.statusRaw,
                "priority": item.priority,
                "dueAt": item.dueAt.map { StudyBackup.string($0) } ?? "",
                "notifiedFor": "",
                "createdAt": StudyBackup.string(item.createdAt),
                "updatedAt": StudyBackup.string(item.updatedAt),
                "archivedAt": item.archivedAt.map { StudyBackup.string($0) } ?? "",
                "memoSourceModule": item.memoSourceModule ?? "",
                "memoSourcePeriod": item.memoSourcePeriod ?? ""
            ]
        }
        return [
            "schemaVersion": 1, "moduleType": raw, "appVersion": Self.appVersion, "exportedAt": exportedAt,
            "categories": categories, "plans": plans, "completions": completions, "trash": [Any]()
        ]
    }

    private func exportDiary() throws -> [[String: Any]] {
        try context.fetch(FetchDescriptor<DiaryEntry>(sortBy: [SortDescriptor(\.dayKey)])).map { entry in
            [
                "id": entry.id.uuidString.lowercased(),
                "date": entry.dayKey,
                "title": entry.title,
                "category": entry.categoryRaw,
                "tags": entry.tags,
                "duration_min": entry.durationMinutes.map { $0 as Any } ?? NSNull(),
                "content": entry.content,
                "createdAt": StudyBackup.string(entry.createdAt),
                "updatedAt": StudyBackup.string(entry.updatedAt)
            ]
        }
    }

    // MARK: Preview (10.5, 10.7)

    func parse(_ data: Data) throws -> BackupPreview {
        guard data.count <= Self.maxBytes else {
            throw AuxiliaryError.message("备份文件超过 \(Self.maxBytes / 1024 / 1024) MB，无法导入。")
        }
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AuxiliaryError.message("文件不是有效的 JSON。")
        }
        var modules: [String: [String: Any]] = [:]
        let webKeys = BackupSection.webModules.map(\.rawValue)
        if root["backupType"] as? String == "full", let raw = root["modules"] as? [String: Any] {
            for key in webKeys { if let module = raw[key] as? [String: Any] { modules[key] = module } }
        } else if root["plans"] != nil {
            // Web single-module backup (`exportBackup`): moduleType missing means the plan module.
            let type = root["moduleType"] as? String ?? "plan"
            guard webKeys.contains(type) else { throw AuxiliaryError.message("无法识别备份所属模块。") }
            modules[type] = root
        }
        let extras = root["ios"] as? [String: Any] ?? [:]
        guard !modules.isEmpty || !extras.isEmpty else {
            throw AuxiliaryError.message("不是可识别的慢慢计划备份文件。")
        }

        var sections: [BackupSectionPreview] = []
        for section in BackupSection.webModules {
            guard let module = modules[section.rawValue] else { continue }
            guard module["schemaVersion"] as? Int == 1,
                  let plans = module["plans"] as? [[String: Any]],
                  plans.allSatisfy({ $0["id"] is String && $0["title"] is String })
            else { throw AuxiliaryError.message("「\(section.label)」数据格式不正确，或版本不受支持。") }
            guard plans.count <= Self.maxRecordsPerSection else {
                throw AuxiliaryError.message("「\(section.label)」超过导入上限（\(Self.maxRecordsPerSection) 条）。")
            }
            let local = try localIDs(section)
            let conflicts = plans.filter { local.contains(Self.uuid(for: $0["id"] as? String ?? "")) }.count
            sections.append(BackupSectionPreview(section: section, recordCount: plans.count,
                                                 conflictCount: conflicts, localCount: local.count))
        }
        if let study = extras["languageStudy"] {
            let backup = try StudyBackup.parse(try JSONSerialization.data(withJSONObject: study))
            let localCount = try context.fetchCount(FetchDescriptor<StudyItem>())
            // Language study restore always replaces (Web behaviour), so every local item counts as a conflict.
            sections.append(BackupSectionPreview(section: .languageStudy, recordCount: backup.items.count,
                                                 conflictCount: localCount, localCount: localCount))
        }
        if let tools = extras["aiTools"] {
            let incoming = try AIToolRepository(context: context).parseBackup(try JSONSerialization.data(withJSONObject: tools))
            sections.append(BackupSectionPreview(section: .aiTools, recordCount: incoming.tools.count,
                                                 conflictCount: incoming.updatedCount,
                                                 localCount: try context.fetchCount(FetchDescriptor<AITool>())))
        }
        if let diary = extras["diary"] as? [[String: Any]] {
            let local = try localIDs(.diary)
            let conflicts = diary.filter { local.contains(Self.uuid(for: $0["id"] as? String ?? "")) }.count
            sections.append(BackupSectionPreview(section: .diary, recordCount: diary.count,
                                                 conflictCount: conflicts, localCount: local.count))
        }
        return BackupPreview(
            source: root["platform"] as? String == "ios" || !extras.isEmpty ? "iOS" : "Web",
            appVersion: root["appVersion"] as? String,
            exportedAt: StudyBackup.date(root["exportedAt"]),
            sections: sections,
            modules: modules,
            extras: extras
        )
    }

    // MARK: Apply (10.6)

    /// Imports only the selected sections. Sections not selected, or missing from the file, are never touched.
    func apply(_ preview: BackupPreview, sections: Set<BackupSection>, mode: ImportMode) throws {
        do {
            for section in BackupSection.webModules where sections.contains(section) {
                guard let module = preview.modules[section.rawValue] else { continue }
                if let workspace = section.workspaceModule {
                    try importModule(workspace, module, mode: mode)
                } else {
                    try importPlans(module, mode: mode)
                }
            }
            if sections.contains(.diary), let rows = preview.extras["diary"] as? [[String: Any]] {
                try importDiary(rows, mode: mode)
            }
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        // These repositories validate and save on their own.
        if sections.contains(.aiTools), let raw = preview.extras["aiTools"] {
            let repository = AIToolRepository(context: context)
            let incoming = try repository.parseBackup(try JSONSerialization.data(withJSONObject: raw))
            if mode == .replace {
                // Categories are kept and merged so the default list is not re-seeded.
                try context.delete(model: AITool.self)
            }
            try repository.merge(incoming)
        }
        if sections.contains(.languageStudy), let raw = preview.extras["languageStudy"] {
            let backup = try StudyBackup.parse(try JSONSerialization.data(withJSONObject: raw))
            try StudyRepository(context: context).replaceAll(with: backup)
        }
        if sections.contains(.plan) {
            // Reminders belong to plans that may have changed ids or dates; they are rebuilt on next save.
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        }
    }

    private func importPlans(_ module: [String: Any], mode: ImportMode) throws {
        if mode == .replace {
            try context.delete(model: TaskItem.self)
            try context.delete(model: PlanCompletion.self)
            try context.delete(model: PlannerCategory.self)
        }
        var names = try mode == .replace ? [] : context.fetch(
            FetchDescriptor<PlannerCategory>(sortBy: [SortDescriptor(\.sortOrder)])).map(\.name)
        for name in Self.strings(module["categories"]) where !names.contains(name) {
            context.insert(PlannerCategory(name: name, sortOrder: names.count))
            names.append(name)
        }
        let existing = try mode == .replace ? [:] : Dictionary(
            context.fetch(FetchDescriptor<TaskItem>()).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var idMap: [String: UUID] = [:]
        for row in module["plans"] as? [[String: Any]] ?? [] {
            guard let webID = row["id"] as? String, let title = row["title"] as? String,
                  let period = PlanPeriod(rawValue: row["period"] as? String ?? "") else { continue }
            let id = Self.uuid(for: webID)
            idMap[webID] = id
            let plan = existing[id] ?? {
                let created = TaskItem(id: id, title: title)
                context.insert(created)
                return created
            }()
            let unscheduled = row["iosUnscheduled"] as? Bool == true
            plan.title = String(title.prefix(100))
            plan.notes = String((row["note"] as? String ?? "").prefix(500))
            plan.referenceURL = Self.nonEmpty(row["referenceUrl"])
            plan.periodRaw = unscheduled ? nil : period.rawValue
            plan.cycleId = period.isRandom ? row["cycleId"] as? String : nil
            plan.category = row["category"] as? String ?? names.first
            plan.priority = min(max(row["priority"] as? Int ?? 1, 1), 5)
            plan.dueAt = StudyBackup.date(row["dueAt"])
            plan.archivedAt = StudyBackup.date(row["archivedAt"])
            plan.createdAt = StudyBackup.date(row["createdAt"]) ?? plan.createdAt
            plan.updatedAt = StudyBackup.date(row["updatedAt"]) ?? .now
            plan.isCompleted = unscheduled && row["status"] as? String == ItemStatus.done.rawValue
            plan.syncState = "pending"
        }
        var keys = try mode == .replace ? Set<String>() : Set(context.fetch(FetchDescriptor<PlanCompletion>()).map(\.key))
        for (key, value) in module["completions"] as? [String: Any] ?? [:] where value as? Bool == true {
            let parts = key.components(separatedBy: "|")
            guard parts.count >= 3, let period = PlanPeriod(rawValue: parts[parts.count - 2]) else { continue }
            let webID = parts.dropLast(2).joined(separator: "|")
            guard let planID = idMap[webID] ?? UUID(uuidString: webID) else { continue }
            let completion = PlanCompletion(planID: planID, period: period, periodKey: parts[parts.count - 1])
            if keys.insert(completion.key).inserted { context.insert(completion) }
        }
    }

    private func importModule(_ workspace: WorkspaceModule, _ module: [String: Any], mode: ImportMode) throws {
        let raw = workspace.rawValue
        if mode == .replace {
            try context.delete(model: ModuleItem.self, where: #Predicate { $0.moduleRaw == raw })
            try context.delete(model: ModuleCategory.self, where: #Predicate { $0.moduleRaw == raw })
        }
        var names = try mode == .replace ? [] : context.fetch(FetchDescriptor<ModuleCategory>(
            predicate: #Predicate { $0.moduleRaw == raw }, sortBy: [SortDescriptor(\.sortOrder)])).map(\.name)
        for name in Self.strings(module["categories"]) where !names.contains(name) {
            context.insert(ModuleCategory(module: workspace, name: name, sortOrder: names.count))
            names.append(name)
        }
        let existing = try mode == .replace ? [:] : Dictionary(
            context.fetch(FetchDescriptor<ModuleItem>(predicate: #Predicate { $0.moduleRaw == raw }))
                .map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let completed = (module["completions"] as? [String: Any] ?? [:])
            .filter { $0.value as? Bool == true }.map(\.key).sorted()
        for row in module["plans"] as? [[String: Any]] ?? [] {
            guard let webID = row["id"] as? String, let title = row["title"] as? String else { continue }
            let id = Self.uuid(for: webID)
            let category = row["category"] as? String ?? names.last ?? workspace.defaultCategories.last ?? "其他"
            let item = existing[id] ?? {
                let created = ModuleItem(id: id, module: workspace, title: title, category: category)
                context.insert(created)
                return created
            }()
            item.title = String(title.prefix(100))
            item.notes = String((row["note"] as? String ?? "").prefix(500))
            item.referenceURL = Self.nonEmpty(row["referenceUrl"])
            item.category = category
            item.statusRaw = ItemStatus(rawValue: row["status"] as? String ?? "")?.rawValue ?? ItemStatus.pending.rawValue
            item.priority = min(max(row["priority"] as? Int ?? 1, 1), 5)
            item.dueAt = StudyBackup.date(row["dueAt"])
            item.archivedAt = StudyBackup.date(row["archivedAt"])
            item.memoSourceModule = Self.nonEmpty(row["memoSourceModule"])
            item.memoSourcePeriod = Self.nonEmpty(row["memoSourcePeriod"])
            item.createdAt = StudyBackup.date(row["createdAt"]) ?? item.createdAt
            item.updatedAt = StudyBackup.date(row["updatedAt"]) ?? .now
            item.syncState = "pending"
            // Re-key completion onto the iOS id; organize keeps its latest daily key.
            if let key = completed.last(where: { $0.hasPrefix(webID + "|") }) {
                item.completionKey = id.uuidString.lowercased() + String(key.dropFirst(webID.count))
            } else if mode == .replace || existing[id] == nil {
                item.completionKey = nil
            }
        }
    }

    private func importDiary(_ rows: [[String: Any]], mode: ImportMode) throws {
        if mode == .replace { try context.delete(model: DiaryEntry.self) }
        let existing = try mode == .replace ? [:] : Dictionary(
            context.fetch(FetchDescriptor<DiaryEntry>()).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for row in rows {
            guard let webID = row["id"] as? String, let title = row["title"] as? String,
                  let dayKey = row["date"] as? String, DiaryRepository.date(fromDayKey: dayKey) != nil else { continue }
            let id = Self.uuid(for: webID)
            let entry = existing[id] ?? {
                let created = DiaryEntry(dayKey: dayKey, title: title)
                created.id = id
                context.insert(created)
                return created
            }()
            entry.dayKey = dayKey
            entry.title = String(title.prefix(DiaryRules.titleMax))
            entry.categoryRaw = DiaryCategory(rawValue: row["category"] as? String ?? "")?.rawValue ?? DiaryCategory.other.rawValue
            entry.tags = Array(Self.strings(row["tags"]).prefix(DiaryRules.maxTags))
            entry.durationMinutes = (row["duration_min"] as? Int).flatMap { DiaryRules.durationRange.contains($0) ? $0 : nil }
            entry.content = row["content"] as? String ?? ""
            entry.createdAt = StudyBackup.date(row["createdAt"]) ?? entry.createdAt
            entry.updatedAt = StudyBackup.date(row["updatedAt"]) ?? .now
            entry.syncState = "pending"
        }
    }

    // MARK: Clear (10.8)

    func localCount(_ section: BackupSection) throws -> Int {
        switch section {
        case .languageStudy: return try context.fetchCount(FetchDescriptor<StudyItem>())
        case .aiTools: return try context.fetchCount(FetchDescriptor<AITool>())
        default: return try localIDs(section).count
        }
    }

    func clear(_ sections: Set<BackupSection>) throws {
        do {
            for section in sections {
                switch section {
                case .plan:
                    try context.delete(model: TaskItem.self)
                    try context.delete(model: PlanCompletion.self)
                    try context.delete(model: PlannerCategory.self)
                case .languageStudy:
                    try context.delete(model: StudyItem.self)
                    try context.delete(model: StudyRecord.self)
                    try context.delete(model: StudyNote.self)
                case .aiTools:
                    // The Web default tool list is seeded again on next open, as on Web after clearing storage.
                    try context.delete(model: AITool.self)
                    try context.delete(model: AIToolCategory.self)
                case .diary:
                    try context.delete(model: DiaryEntry.self)
                case .work, .language, .organize, .results, .future, .memo:
                    let raw = section.rawValue
                    try context.delete(model: ModuleItem.self, where: #Predicate { $0.moduleRaw == raw })
                    try context.delete(model: ModuleCategory.self, where: #Predicate { $0.moduleRaw == raw })
                }
            }
            try context.save()
        } catch {
            context.rollback()
            throw PlannerError.saveFailed(error.localizedDescription)
        }
        if sections.contains(.plan) {
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        }
    }

    // MARK: Helpers

    private func localIDs(_ section: BackupSection) throws -> Set<UUID> {
        switch section {
        case .plan:
            return Set(try context.fetch(FetchDescriptor<TaskItem>()).map(\.id))
        case .diary:
            return Set(try context.fetch(FetchDescriptor<DiaryEntry>()).map(\.id))
        case .languageStudy, .aiTools:
            return []
        case .work, .language, .organize, .results, .future, .memo:
            let raw = section.rawValue
            return Set(try context.fetch(FetchDescriptor<ModuleItem>(predicate: #Predicate { $0.moduleRaw == raw })).map(\.id))
        }
    }

    /// Web ids are arbitrary strings; non-UUID ids map to a stable name-based UUID so re-imports update in place.
    static func uuid(for webID: String) -> UUID {
        if let id = UUID(uuidString: webID) { return id }
        var b = Array(SHA256.hash(data: Data("manman-planner:\(webID)".utf8)).prefix(16))
        b[6] = (b[6] & 0x0F) | 0x50
        b[8] = (b[8] & 0x3F) | 0x80
        return UUID(uuid: (b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7],
                           b[8], b[9], b[10], b[11], b[12], b[13], b[14], b[15]))
    }

    private static func object(_ data: Data) throws -> Any {
        try JSONSerialization.jsonObject(with: data)
    }

    private static func strings(_ value: Any?) -> [String] {
        (value as? [Any] ?? []).compactMap { $0 as? String }.filter { !$0.isEmpty }
    }

    private static func nonEmpty(_ value: Any?) -> String? {
        guard let text = value as? String, !text.isEmpty else { return nil }
        return text
    }
}
