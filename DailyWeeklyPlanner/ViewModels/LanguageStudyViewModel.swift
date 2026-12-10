import Foundation
import Observation

enum StudyTab: String, CaseIterable, Identifiable {
    case home, content, toeic, practice, review, records, data

    var id: String { rawValue }

    /// Web `TABS` labels.
    var title: String {
        switch self {
        case .home: return "学习首页"
        case .content: return "学习内容"
        case .toeic: return "托业题库"
        case .practice: return "练习中心"
        case .review: return "错题管理"
        case .records: return "学习记录"
        case .data: return "数据管理"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house"
        case .content: return "list.bullet.rectangle"
        case .toeic: return "headphones"
        case .practice: return "pencil.and.list.clipboard"
        case .review: return "arrow.triangle.2.circlepath"
        case .records: return "clock"
        case .data: return "externaldrive"
        }
    }
}

/// One TOEIC page: a fixed number of questions (Part 1–2) or one question group (Part 3–4).
struct ToeicPage: Identifiable, Hashable {
    let label: String
    let itemIDs: [String]
    var id: String { label }
}

@MainActor
@Observable
final class LanguageStudyViewModel {
    var tab: StudyTab = .home
    var query = ""
    var languageFilter: String?
    var typeFilter: StudyType?
    var unitFilter: String?          // "" = items without unit
    var statusFilter: StudyStatus?
    var sort: StudySort = .studied
    var errorMessage: String?
    var feedbackMessage: String?
    var pendingImport: StudyBackup?
    private(set) var items: [StudyItem] = []
    private(set) var records: [StudyRecord] = []
    private(set) var noteCount = 0
    private(set) var practiceItemID: String?

    private let repository: StudyRepository

    init(repository: StudyRepository) {
        self.repository = repository
    }

    // MARK: - Loading

    func reload() {
        do {
            items = try repository.items()
            records = try repository.records()
            noteCount = try repository.noteCount()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func item(withID id: String) -> StudyItem? { items.first { $0.itemID == id } }

    // MARK: - Home

    func count(_ status: StudyStatus) -> Int { items.filter { $0.status == status }.count }

    var recentItems: [StudyItem] {
        Array(items.sorted { ($0.lastStudiedAt ?? $0.updatedAt) > ($1.lastStudiedAt ?? $1.updatedAt) }.prefix(4))
    }

    // MARK: - Content list (Web `filteredContent`)

    private var baseFiltered: [StudyItem] {
        items.filter {
            (languageFilter == nil || $0.language == languageFilter)
                && (typeFilter == nil || $0.type == typeFilter)
        }
    }

    var unitOptions: [String] {
        Array(Set(baseFiltered.map(\.unit).filter { !$0.isEmpty })).sorted()
    }

    var hasItemsWithoutUnit: Bool { baseFiltered.contains { $0.unit.isEmpty } }

    var filteredContent: [StudyItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return sorted(baseFiltered.filter { x in
            (statusFilter == nil || x.status == statusFilter)
                && (unitFilter == nil || x.unit == unitFilter)
                && (q.isEmpty || [x.title, x.prompt, x.answer, x.notes, x.category, x.unit, x.level]
                    .joined(separator: " ").lowercased().contains(q))
        })
    }

    var isFiltering: Bool {
        !query.isEmpty || languageFilter != nil || typeFilter != nil || unitFilter != nil || statusFilter != nil
    }

    var reviewItems: [StudyItem] { sorted(items.filter { $0.status == .review }) }

    func sorted(_ list: [StudyItem]) -> [StudyItem] {
        list.sorted { a, b in
            switch sort {
            case .title: return a.title.localizedStandardCompare(b.title) == .orderedAscending
            case .created: return a.createdAt > b.createdAt
            case .updated: return a.updatedAt > b.updatedAt
            case .studied:
                if (a.lastStudiedAt == nil) != (b.lastStudiedAt == nil) { return a.lastStudiedAt != nil }
                return (a.lastStudiedAt ?? a.updatedAt) > (b.lastStudiedAt ?? b.updatedAt)
            }
        }
    }

    // MARK: - Practice (Web `practiceHtml`)

    var practiceItem: StudyItem? {
        practiceItemID.flatMap(item(withID:)).flatMap { $0.status == .mastered ? nil : $0 }
    }

    /// Picks a random non-mastered item; items marked for review come first.
    func nextPractice() {
        let pool = items.filter { $0.status != .mastered && $0.itemID != practiceItemID }
        let review = pool.filter { $0.status == .review }
        let source = review.isEmpty ? pool : review
        let fallback = items.filter { $0.status != .mastered }
        guard let next = source.randomElement() ?? fallback.randomElement() else {
            practiceItemID = nil
            return
        }
        practiceItemID = next.itemID
        ensureStarted(next)
    }

    // MARK: - TOEIC index

    private var examItems: [StudyItem] { items.filter { $0.exam != nil } }

    var toeicSets: [Int] { Array(Set(examItems.compactMap(\.exam?.set))).sorted() }

    func toeicTests(set: Int) -> [Int] {
        Array(Set(examItems.compactMap { $0.exam?.set == set ? $0.exam?.test : nil })).sorted()
    }

    func toeicParts(set: Int, test: Int) -> [Int] {
        Array(Set(examItems.compactMap { x -> Int? in
            guard let e = x.exam, e.set == set, e.test == test else { return nil }
            return e.part
        })).sorted()
    }

    func toeicItems(set: Int, test: Int, part: Int) -> [StudyItem] {
        examItems
            .filter { $0.exam?.set == set && $0.exam?.test == test && $0.exam?.part == part }
            .sorted { ($0.exam?.number ?? 0) < ($1.exam?.number ?? 0) }
    }

    /// Web `toeicPages`.
    func toeicPages(set: Int, test: Int, part: Int) -> [ToeicPage] {
        let list = toeicItems(set: set, test: test, part: part)
        var groups: [[StudyItem]] = []
        if part >= 3 {
            let grouped = Dictionary(grouping: list) { $0.exam?.groupStart ?? 0 }
            groups = grouped.keys.sorted().compactMap { grouped[$0] }
        } else {
            let size = StudyExam.pageSize[part] ?? 5
            groups = stride(from: 0, to: list.count, by: size).map { Array(list[$0..<min($0 + size, list.count)]) }
        }
        return groups.compactMap { group in
            guard let a = group.first?.exam?.number, let b = group.last?.exam?.number else { return nil }
            return ToeicPage(label: a == b ? "\(a)" : "\(a)–\(b)", itemIDs: group.map(\.itemID))
        }
    }

    /// "已答 x/y · 答对 a/b" (Web `progressText`).
    func progressText(_ list: [StudyItem]) -> String {
        let answered = list.filter { $0.pick != nil }
        let judged = answered.filter { $0.correctLetter != nil }
        let right = judged.filter { $0.pick == $0.correctLetter }
        var text = "已答 \(answered.count)/\(list.count)"
        if !judged.isEmpty { text += " · 答对 \(right.count)/\(judged.count)" }
        return text
    }

    // MARK: - Actions

    /// Returns nil on success, otherwise an error message for the editor.
    func save(_ draft: StudyItemDraft, editing item: StudyItem?) -> String? {
        do {
            try repository.save(draft, editing: item)
            reload()
            feedbackMessage = item == nil ? "学习内容已保存" : "学习内容已更新"
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    func delete(_ item: StudyItem) {
        if practiceItemID == item.itemID { practiceItemID = nil }
        run("学习内容已删除，历史记录和笔记已保留") { try repository.delete(item) }
    }

    func act(_ action: StudyAction, on item: StudyItem) {
        run("已记录：\(action.label)") { try repository.record(action, on: item) }
    }

    /// Opening a not-started item moves it to learning (Web `ensureStarted`).
    func ensureStarted(_ item: StudyItem) {
        guard item.status == .notStarted else { return }
        run(nil) { try repository.record(.start, on: item) }
    }

    func pick(_ letter: String, for item: StudyItem) {
        run(nil) { try repository.pick(letter, for: item) }
    }

    func clearPicks(_ list: [StudyItem]) {
        run("已清除本页作答") { try repository.clearPicks(list) }
    }

    func notes(for item: StudyItem) -> [StudyNote] {
        (try? repository.notes(for: item.itemID)) ?? []
    }

    func addNote(_ text: String, to item: StudyItem) -> Bool {
        run("笔记已添加") { try repository.addNote(text, to: item) }
    }

    func updateNote(_ note: StudyNote, text: String) -> Bool {
        run("笔记已更新") { try repository.updateNote(note, text: text) }
    }

    func deleteNote(_ note: StudyNote) {
        run("笔记已删除") { try repository.deleteNote(note) }
    }

    // MARK: - Import / export

    func prepareImport(from url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            pendingImport = try StudyBackup.parse(data)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func confirmImport() {
        guard let backup = pendingImport else { return }
        pendingImport = nil
        if run("学习数据已导入", { try repository.replaceAll(with: backup) }) {
            tab = .home
            practiceItemID = nil
        }
    }

    func exportBackup() -> StudyBackupDocument? {
        do {
            return StudyBackupDocument(data: try repository.exportJSON())
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    var exportFileName: String {
        "language-study-backup-\(PlannerCalendar.current.dayKey(.now))"
    }

    @discardableResult
    private func run(_ success: String?, _ action: () throws -> Void) -> Bool {
        do {
            try action()
            reload()
            if let success { feedbackMessage = success }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
