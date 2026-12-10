import Foundation
import Observation

enum DiaryMode: String, CaseIterable, Identifiable {
    case week = "周"
    case day = "日"

    var id: String { rawValue }
}

@MainActor
@Observable
final class DiaryViewModel {
    var mode: DiaryMode = .week { didSet { reload() } }
    var selectedDate: Date { didSet { reload() } }
    var keyword = "" { didSet { reload() } }
    var categoryFilter: DiaryCategory? { didSet { reload() } }
    var errorMessage: String?
    var feedbackMessage: String?
    private(set) var entries: [DiaryEntry] = []

    let calendar: PlannerCalendar
    private let repository: DiaryRepository

    init(repository: DiaryRepository, calendar: PlannerCalendar = .current) {
        self.repository = repository
        self.calendar = calendar
        self.selectedDate = calendar.calendar.startOfDay(for: .now)
    }

    var isSearching: Bool { !keyword.trimmingCharacters(in: .whitespaces).isEmpty }

    var title: String {
        switch mode {
        case .day:
            return selectedDate.formatted(.dateTime.year().month().day().weekday(.abbreviated))
        case .week:
            let days = calendar.weekDates(containing: selectedDate)
            guard let first = days.first, let last = days.last else { return "" }
            return first.formatted(.dateTime.month().day()) + " – " + last.formatted(.dateTime.month().day())
        }
    }

    /// Entries grouped by day, newest day first (Web week / day / search lists).
    var groupedEntries: [(dayKey: String, entries: [DiaryEntry])] {
        let grouped = Dictionary(grouping: entries, by: \.dayKey)
        return grouped.keys.sorted(by: >).map { ($0, grouped[$0] ?? []) }
    }

    /// Weekly review: entry count, minutes and category breakdown of the visible entries.
    var totalMinutes: Int { entries.compactMap(\.durationMinutes).reduce(0, +) }

    var categoryCounts: [(category: DiaryCategory, count: Int)] {
        DiaryCategory.allCases.compactMap { category in
            let count = entries.filter { $0.category == category }.count
            return count > 0 ? (category, count) : nil
        }
    }

    func reload() {
        do {
            if isSearching {
                entries = try repository.search(keyword, category: categoryFilter)
            } else {
                let keys = mode == .day
                    ? [calendar.dayKey(selectedDate)]
                    : calendar.weekDates(containing: selectedDate).map(calendar.dayKey)
                entries = try repository.entries(dayKeys: keys)
                    .filter { categoryFilter == nil || $0.category == categoryFilter }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func move(_ step: Int) {
        selectedDate = calendar.calendar.date(byAdding: .day, value: mode == .week ? step * 7 : step, to: selectedDate) ?? selectedDate
    }

    func goToToday() { selectedDate = calendar.calendar.startOfDay(for: .now) }

    func dayTitle(_ key: String) -> String {
        DiaryRepository.date(fromDayKey: key, calendar: calendar)?
            .formatted(.dateTime.month().day().weekday(.wide)) ?? key
    }

    func newDraft() -> DiaryDraft {
        var draft = DiaryDraft()
        draft.date = mode == .day ? selectedDate : .now
        if let categoryFilter { draft.category = categoryFilter }
        return draft
    }

    func save(_ draft: DiaryDraft, editing entry: DiaryEntry?) -> String? {
        do {
            try repository.save(draft, editing: entry)
            reload()
            feedbackMessage = entry == nil ? "日记已保存" : "日记已更新"
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    func delete(_ entry: DiaryEntry) {
        do {
            try repository.delete(entry)
            reload()
            feedbackMessage = "日记已删除"
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

@MainActor
@Observable
final class AIToolsViewModel {
    var query = ""
    var categoryFilter: String?
    var ratingFilter: Int?          // 0 = not rated
    var sort: AIToolSort = .rating
    var showHidden = false
    var errorMessage: String?
    var feedbackMessage: String?
    var pendingImport: AIToolImport?
    private(set) var tools: [AITool] = []
    private(set) var categories: [String] = AIToolDefaults.categories

    private let repository: AIToolRepository

    init(repository: AIToolRepository) {
        self.repository = repository
    }

    var visibleTools: [AITool] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        let filtered = tools.filter { t in
            (showHidden || t.visible)
                && (categoryFilter == nil || t.category == categoryFilter)
                && (ratingFilter == nil || (ratingFilter == 0 ? t.rating == nil : t.rating == ratingFilter))
                && (q.isEmpty || [t.shortName, t.fullName, t.url, t.primaryFunction, t.category, t.note]
                    .joined(separator: " ").lowercased().contains(q))
        }
        return filtered.sorted { a, b in
            switch sort {
            case .rating:
                if (a.rating ?? 0) != (b.rating ?? 0) { return (a.rating ?? 0) > (b.rating ?? 0) }
                return a.shortName.localizedStandardCompare(b.shortName) == .orderedAscending
            case .name:
                return a.shortName.localizedStandardCompare(b.shortName) == .orderedAscending
            case .clicks:
                return a.clickCount > b.clickCount
            case .recent:
                return (a.lastClickedAt ?? .distantPast) > (b.lastClickedAt ?? .distantPast)
            }
        }
    }

    var hiddenCount: Int { tools.filter { !$0.visible }.count }

    func reload() {
        do {
            tools = try repository.tools()
            categories = try repository.categories()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func save(_ draft: AIToolDraft, editing tool: AITool?) -> String? {
        do {
            try repository.save(draft, editing: tool)
            reload()
            feedbackMessage = tool == nil ? "工具已添加" : "工具已更新"
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    func toggleVisible(_ tool: AITool) { run(tool.visible ? "已隐藏" : "已显示") { try repository.setVisible(tool, !tool.visible) } }
    func recordClick(_ tool: AITool) { run(nil) { try repository.recordClick(tool) } }
    func delete(_ tool: AITool) { run("工具已删除") { try repository.delete(tool) } }
    func addCategory(_ name: String) { run("分类已添加") { try repository.addCategory(name) } }

    func prepareImport(from url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            pendingImport = try repository.parseBackup(try Data(contentsOf: url))
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func confirmImport() {
        guard let incoming = pendingImport else { return }
        pendingImport = nil
        run("JSON 数据导入完成") { try repository.merge(incoming) }
    }

    func exportBackup() -> StudyBackupDocument? {
        do {
            return StudyBackupDocument(data: try repository.exportJSON())
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    private func run(_ success: String?, _ action: () throws -> Void) {
        do {
            try action()
            reload()
            if let success { feedbackMessage = success }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
