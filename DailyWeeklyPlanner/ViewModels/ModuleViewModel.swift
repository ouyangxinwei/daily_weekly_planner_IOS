import Foundation
import Observation

/// Shared category-management surface used by `CategoryManagerView`.
@MainActor
protocol CategoryManaging: AnyObject, Observable {
    var categories: [String] { get }
    var errorMessage: String? { get set }
    func addCategory(_ name: String) -> Bool
    func renameCategory(_ old: String, to new: String) -> Bool
    func deleteCategory(_ name: String, movingPlansTo target: String) -> Bool
    func moveCategories(fromOffsets: IndexSet, toOffset: Int)
    func planCount(inCategory name: String) -> Int
    func reload()
}

extension PlannerViewModel: CategoryManaging {}

/// One workspace module screen: list, filters, editing, completion and categories.
@MainActor
@Observable
final class ModuleViewModel: CategoryManaging {
    let module: WorkspaceModule
    var errorMessage: String?
    var feedbackMessage: String?
    var showArchived = false
    var statusFilter: ItemStatus?
    var listOptions = PlanListOptions()
    private(set) var isSaving = false
    private(set) var items: [ModuleItem] = []
    private(set) var archivedItems: [ModuleItem] = []
    private(set) var categories: [String] = []

    private let repository: ModuleRepository
    private let calendar: PlannerCalendar

    init(repository: ModuleRepository, calendar: PlannerCalendar = .current) {
        self.repository = repository
        self.module = repository.module
        self.calendar = calendar
        self.categories = repository.module.defaultCategories
    }

    // MARK: - Derived

    /// Category filter → status filter → search → sort (Web `getPlanList` order).
    var visibleItems: [ModuleItem] {
        let source = showArchived ? archivedItems : items
        let q = listOptions.normalizedQuery
        let filtered = source.filter { item in
            (listOptions.category == PlanListOptions.allCategories || item.category == listOptions.category)
                && (statusFilter == nil || item.status == statusFilter)
                && (q.isEmpty || "\(item.title) \(item.notes) \(item.referenceURL ?? "")".lowercased().contains(q))
        }
        return sort(filtered)
    }

    var isFiltering: Bool { listOptions.isFiltering || statusFilter != nil }
    var completedCount: Int { items.filter(isCompleted).count }

    func item(withID id: UUID) -> ModuleItem? {
        items.first { $0.id == id } ?? archivedItems.first { $0.id == id }
    }

    func isCompleted(_ item: ModuleItem) -> Bool {
        item.isCompleted(on: .now, calendar: calendar)
    }

    func newDraft() -> ModuleItemDraft {
        let preferred = listOptions.category != PlanListOptions.allCategories ? listOptions.category : categories.first
        var draft = ModuleItemDraft(category: preferred ?? module.defaultCategories[0])
        if let statusFilter { draft.status = statusFilter }
        return draft
    }

    // MARK: - Loading

    func reload() {
        do {
            items = try repository.items(archived: false)
            archivedItems = try repository.items(archived: true)
            categories = try repository.categories()
            if listOptions.category != PlanListOptions.allCategories && !categories.contains(listOptions.category) {
                listOptions.category = PlanListOptions.allCategories
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Item actions

    /// Returns nil on success, otherwise a message for the editor.
    func save(_ draft: ModuleItemDraft, editing item: ModuleItem?) -> String? {
        guard !isSaving else { return "Already saving." }
        isSaving = true
        defer { isSaving = false }
        do {
            if let item {
                try repository.update(item, with: draft)
            } else {
                try repository.create(draft)
            }
            reload()
            feedbackMessage = item == nil ? "Item added" : "Item saved"
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    func toggle(_ item: ModuleItem) {
        perform(nil) { try repository.toggleCompletion(of: item, on: .now) }
    }

    func archive(_ item: ModuleItem) {
        perform("Item archived") { try repository.archive(item) }
    }

    func unarchive(_ item: ModuleItem) {
        perform("Item restored") { try repository.unarchive(item) }
    }

    func delete(_ item: ModuleItem) {
        perform("Item deleted") { try repository.delete(item) }
    }

    func clearCompleted() {
        do {
            let count = try repository.clearCompleted(on: .now)
            reload()
            feedbackMessage = "Removed \(count) completed item(s)"
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Categories (CategoryManaging)

    func addCategory(_ name: String) -> Bool {
        attempt("Category added") { try repository.addCategory(name) }
    }

    func renameCategory(_ old: String, to new: String) -> Bool {
        let ok = attempt("Category renamed") { try repository.renameCategory(old, to: new) }
        if ok, listOptions.category == old {
            listOptions.category = new.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ok
    }

    func deleteCategory(_ name: String, movingPlansTo target: String) -> Bool {
        attempt("Category deleted") { try repository.deleteCategory(name, movingItemsTo: target) }
    }

    func moveCategories(fromOffsets: IndexSet, toOffset: Int) {
        _ = attempt(nil) { try repository.moveCategory(fromOffsets: fromOffsets, toOffset: toOffset) }
    }

    func planCount(inCategory name: String) -> Int {
        (try? repository.itemCount(inCategory: name)) ?? 0
    }

    // MARK: - Private

    private func perform(_ success: String?, _ action: () throws -> Void) {
        _ = attempt(success, action)
    }

    private func attempt(_ success: String?, _ action: () throws -> Void) -> Bool {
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

    /// Same ordering rules as plans (`PlanListOptions.sorted`), applied to module items.
    private func sort(_ list: [ModuleItem]) -> [ModuleItem] {
        let base = list.sorted { $0.createdAt < $1.createdAt }
        let indexed = Array(base.enumerated())
        switch listOptions.sort {
        case .defaultOrder, .createdAsc:
            return base
        case .createdDesc:
            return base.reversed()
        case .title:
            return indexed.sorted { a, b in
                let r = a.element.title.localizedStandardCompare(b.element.title)
                return r == .orderedSame ? a.offset < b.offset : r == .orderedAscending
            }.map(\.element)
        case .priorityDesc:
            return indexed.sorted { a, b in
                let doneA = isCompleted(a.element), doneB = isCompleted(b.element)
                if doneA != doneB { return !doneA }
                if a.element.priority != b.element.priority { return a.element.priority > b.element.priority }
                return a.offset < b.offset
            }.map(\.element)
        }
    }
}
