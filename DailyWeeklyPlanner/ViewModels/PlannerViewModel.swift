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
    private(set) var isSaving = false

    private(set) var plans: [TaskItem] = []
    private(set) var archived: [TaskItem] = []
    private var completedKeys: Set<String> = []

    let calendar: PlannerCalendar
    private let repository: PlannerRepository

    init(repository: PlannerRepository, calendar: PlannerCalendar = .current, now: Date = .now) {
        self.repository = repository
        self.calendar = calendar
        self.selectedDate = calendar.calendar.startOfDay(for: now)
    }

    // MARK: - Derived data

    /// Scheduled plans of the current mode for the selected date, highest priority first.
    var visiblePlans: [TaskItem] {
        plans
            .filter { $0.isVisible(in: mode.basePeriod, on: selectedDate, calendar: calendar) }
            .sorted(by: Self.priorityOrder)
    }

    /// Legacy records without a period; only shown in Today.
    var unscheduledPlans: [TaskItem] {
        guard mode == .today else { return [] }
        return plans.filter { !$0.isScheduled }
    }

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

    var completedCount: Int { visiblePlans.filter(isCompleted).count }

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

    func goToPrevious() { selectedDate = calendar.shift(selectedDate, by: -1, period: mode.basePeriod) }
    func goToNext() { selectedDate = calendar.shift(selectedDate, by: 1, period: mode.basePeriod) }
    func goToToday() { selectedDate = calendar.calendar.startOfDay(for: .now) }
    func select(day: Date) { selectedDate = calendar.calendar.startOfDay(for: day) }

    // MARK: - Loading

    func reload() {
        do {
            plans = try repository.allPlans()
            archived = try repository.archivedPlans()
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
        return draft
    }

    /// Creates or updates a plan. Returns true on success so the editor can close.
    @discardableResult
    func save(_ draft: PlanDraft, editing plan: TaskItem?) -> Bool {
        guard !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            if let plan {
                try repository.update(plan, with: draft, on: selectedDate)
            } else {
                let created = try repository.create(draft, on: selectedDate)
                selectedPlanID = created.id
            }
            reload()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func toggle(_ plan: TaskItem) {
        perform { try repository.toggleCompletion(of: plan, on: selectedDate) }
    }

    func archive(_ plan: TaskItem) {
        perform { try repository.archive(plan) }
        if selectedPlanID == plan.id { selectedPlanID = nil }
    }

    func unarchive(_ plan: TaskItem) {
        perform { try repository.unarchive(plan) }
    }

    func delete(_ plan: TaskItem) {
        if selectedPlanID == plan.id { selectedPlanID = nil }
        perform { try repository.delete(plan) }
    }

    private func perform(_ action: () throws -> Void) {
        do {
            try action()
            reload()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private static func priorityOrder(_ lhs: TaskItem, _ rhs: TaskItem) -> Bool {
        if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
        return lhs.createdAt > rhs.createdAt
    }
}
