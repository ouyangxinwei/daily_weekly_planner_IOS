import Foundation
import Observation

enum PlannerMode: String, CaseIterable, Identifiable {
    case today = "Today"
    case week = "Week"
    case month = "Month"
    case year = "Year"

    var id: String { rawValue }

    var basePeriod: PlanPeriod {
        switch self {
        case .today: return .daily
        case .week: return .weekly
        case .month: return .monthly
        case .year: return .yearly
        }
    }
}

@MainActor
@Observable
final class PlannerViewModel {
    var mode: PlannerMode = .today {
        didSet { refreshCompletions() }
    }
    var selectedDate: Date {
        didSet { refreshCompletions() }
    }
    var selectedPlanID: UUID?
    var errorMessage: String?
    /// Short success message shown by the root toast.
    var feedbackMessage: String?
    private(set) var isSaving = false
    var listOptions = PlanListOptions(sort: PlannerViewModel.storedSortMode) {
        didSet { UserDefaults.standard.set(listOptions.sort.rawValue, forKey: Self.sortModeKey) }
    }
    private(set) var categories: [String] = PlanCategory.defaults
    private(set) var reminderAuthorization: ReminderAuthorization = .notDetermined

    private(set) var plans: [TaskItem] = []
    private(set) var archived: [TaskItem] = []
    private var completedKeys: Set<String> = []

    let calendar: PlannerCalendar
    private let repository: PlannerRepository
    private let reminders: ReminderScheduling

    private static let sortModeKey = "planner.sortMode"
    private static var storedSortMode: PlanSortMode {
        UserDefaults.standard.string(forKey: sortModeKey).flatMap(PlanSortMode.init(rawValue:)) ?? .priorityDesc
    }

    init(
        repository: PlannerRepository,
        reminders: ReminderScheduling? = nil,
        calendar: PlannerCalendar = .current,
        now: Date = .now
    ) {
        self.repository = repository
        self.reminders = reminders ?? LocalReminderScheduler()
        self.calendar = calendar
        self.selectedDate = calendar.calendar.startOfDay(for: now)
    }

    // MARK: - Derived data

    /// All scheduled plans of the current period instance, before filtering.
    var periodPlans: [TaskItem] {
        plans.filter { $0.isVisible(in: mode.basePeriod, on: selectedDate, calendar: calendar) }
    }

    /// Period plans after category filter, search and sort (Web `getPlanList` order).
    var visiblePlans: [TaskItem] {
        listOptions.sorted(periodPlans.filter(listOptions.matches)) { self.isCompleted($0) }
    }

    /// Legacy records without a period; only shown in Today.
    var unscheduledPlans: [TaskItem] {
        guard mode == .today else { return [] }
        return plans.filter { !$0.isScheduled && listOptions.matches($0) }
    }

    var periodPlanCount: Int { periodPlans.count }

    var selectedPlan: TaskItem? {
        guard let selectedPlanID else { return nil }
        return plans.first { $0.id == selectedPlanID } ?? archived.first { $0.id == selectedPlanID }
    }

    var isShowingCurrentPeriod: Bool {
        calendar.periodKey(mode.basePeriod, on: selectedDate) == calendar.periodKey(mode.basePeriod, on: .now)
    }

    var weekDates: [Date] { calendar.weekDates(containing: selectedDate) }

    var periodTitle: String {
        switch mode {
        case .today:
            return selectedDate.formatted(.dateTime.weekday(.wide).month(.wide).day().year())
        case .week:
            let dates = weekDates
            guard let first = dates.first, let last = dates.last else { return "" }
            return first.formatted(.dateTime.month(.abbreviated).day()) + " – "
                + last.formatted(.dateTime.month(.abbreviated).day().year())
        case .month:
            return selectedDate.formatted(.dateTime.month(.wide).year())
        case .year:
            return selectedDate.formatted(.dateTime.year())
        }
    }

    var completedCount: Int { periodPlans.filter { isCompleted($0) }.count }

    func isCompleted(_ plan: TaskItem) -> Bool {
        guard let period = plan.period else { return plan.isCompleted }
        let key = PlannerCalendar.completionKey(
            planID: plan.id,
            period: period,
            periodKey: calendar.periodKey(period, on: selectedDate)
        )
        return completedKeys.contains(key)
    }

    // MARK: - Navigation

    /// Shows `plan` from global search: switches to its period view, clears filters and selects it.
    func open(_ plan: TaskItem) {
        switch plan.period?.basePeriod {
        case .weekly: mode = .week
        case .monthly: mode = .month
        case .yearly: mode = .year
        default: mode = .today
        }
        listOptions.query = ""
        listOptions.category = PlanListOptions.allCategories
        selectedPlanID = plan.id
    }

    func goToPrevious() { selectedDate = calendar.shift(selectedDate, by: -1, period: mode.basePeriod) }
    func goToNext() { selectedDate = calendar.shift(selectedDate, by: 1, period: mode.basePeriod) }
    func goToToday() { selectedDate = calendar.calendar.startOfDay(for: .now) }
    func select(day: Date) { selectedDate = calendar.calendar.startOfDay(for: day) }

    // MARK: - Loading

    func reload() {
        do {
            plans = try repository.allPlans()
            archived = try repository.archivedPlans()
            categories = try repository.categories()
            if listOptions.category != PlanListOptions.allCategories && !categories.contains(listOptions.category) {
                listOptions.category = PlanListOptions.allCategories
            }
            refreshCompletions()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func refreshCompletions() {
        let keys = Set(PlanPeriod.allCases.map { calendar.periodKey($0, on: selectedDate) })
        do {
            completedKeys = try repository.completedKeys(periodKeys: keys)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Actions

    func newDraft() -> PlanDraft {
        var draft = PlanDraft()
        draft.period = mode.basePeriod
        if !categories.contains(draft.category), let first = categories.first {
            draft.category = first // Web fallback = categories[0]
        }
        if listOptions.category != PlanListOptions.allCategories {
            draft.category = listOptions.category
        }
        return draft
    }

    /// Creates or updates a plan. Returns nil on success, or an error message the editor shows inline
    /// (a root alert cannot appear above a presented sheet).
    @discardableResult
    func save(_ draft: PlanDraft, editing plan: TaskItem?) -> String? {
        guard !isSaving else { return "Already saving." }
        isSaving = true
        defer { isSaving = false }
        do {
            let saved: TaskItem
            if let plan {
                try repository.update(plan, with: draft, on: selectedDate)
                saved = plan
            } else {
                saved = try repository.create(draft, on: selectedDate)
                selectedPlanID = saved.id
            }
            reload()
            syncReminder(for: saved, requestingAuthorization: draft.hasDueAt)
            feedbackMessage = plan == nil ? "Plan added" : "Plan saved"
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    func toggle(_ plan: TaskItem) {
        perform { try repository.toggleCompletion(of: plan, on: selectedDate) }
    }

    func archive(_ plan: TaskItem) {
        reminders.cancel(planID: plan.id)
        perform(success: "Plan archived") { try repository.archive(plan) }
        if selectedPlanID == plan.id { selectedPlanID = nil }
    }

    func unarchive(_ plan: TaskItem) {
        perform(success: "Plan restored") { try repository.unarchive(plan) }
        syncReminder(for: plan, requestingAuthorization: false)
    }

    func delete(_ plan: TaskItem) {
        if selectedPlanID == plan.id { selectedPlanID = nil }
        reminders.cancel(planID: plan.id)
        perform(success: "Plan deleted") { try repository.delete(plan) }
    }

    // MARK: - Categories

    func addCategory(_ name: String) -> Bool {
        attempt(success: "Category added") { try repository.addCategory(name) }
    }

    func renameCategory(_ old: String, to new: String) -> Bool {
        let ok = attempt(success: "Category renamed") { try repository.renameCategory(old, to: new) }
        if ok, listOptions.category == old {
            listOptions.category = new.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ok
    }

    func deleteCategory(_ name: String, movingPlansTo target: String) -> Bool {
        attempt(success: "Category deleted") { try repository.deleteCategory(name, movingPlansTo: target) }
    }

    func moveCategories(fromOffsets: IndexSet, toOffset: Int) {
        _ = attempt { try repository.moveCategory(fromOffsets: fromOffsets, toOffset: toOffset) }
    }

    func planCount(inCategory name: String) -> Int {
        (try? repository.planCount(inCategory: name)) ?? 0
    }

    // MARK: - Reminders

    func refreshReminderAuthorization() async {
        reminderAuthorization = await reminders.authorizationStatus()
    }

    /// Called when the user turns on a due time in the editor.
    func requestReminderAuthorization() async {
        reminderAuthorization = await reminders.requestAuthorization()
    }

    private func syncReminder(for plan: TaskItem, requestingAuthorization: Bool) {
        Task {
            if requestingAuthorization && reminderAuthorization == .notDetermined {
                reminderAuthorization = await reminders.requestAuthorization()
            }
            await reminders.sync(plan)
        }
    }

    private func attempt(success: String? = nil, _ action: () throws -> Void) -> Bool {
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

    private func perform(success: String? = nil, _ action: () throws -> Void) {
        do {
            try action()
            reload()
            if let success { feedbackMessage = success }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private static func priorityOrder(_ lhs: TaskItem, _ rhs: TaskItem) -> Bool {
        if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
        return lhs.createdAt > rhs.createdAt
    }
}
