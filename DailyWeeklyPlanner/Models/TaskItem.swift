import Foundation
import SwiftData

/// Local-first plan model. Field semantics follow the Web `normalizePlan`.
/// New fields are optional or defaulted so SwiftData can migrate existing stores lightweight.
@Model
final class TaskItem {
    var id: UUID
    var title: String
    var notes: String
    /// Only used by legacy Unscheduled records (`periodRaw == nil`).
    /// Scheduled plans store completion per period instance in `PlanCompletion`.
    var isCompleted: Bool
    var createdAt: Date
    var updatedAt: Date

    /// Local sync marker; not a confirmed remote database column.
    var syncState: String

    /// `PlanPeriod.rawValue`; nil means a legacy Unscheduled record.
    var periodRaw: String? = nil
    /// Period key of the creation period; only set for random plans.
    var cycleId: String? = nil
    var category: String? = nil
    /// 1 (lowest) ... 5 (highest), Web default 1.
    var priority: Int = 1
    /// Reminder / deadline time. Never used to decide period membership.
    var dueAt: Date? = nil
    var archivedAt: Date? = nil
    var referenceURL: String? = nil

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        isCompleted: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        syncState: String = "pending",
        period: PlanPeriod? = nil,
        cycleId: String? = nil,
        category: String? = nil,
        priority: Int = 1,
        dueAt: Date? = nil,
        archivedAt: Date? = nil,
        referenceURL: String? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.syncState = syncState
        self.periodRaw = period?.rawValue
        self.cycleId = cycleId
        self.category = category
        self.priority = priority
        self.dueAt = dueAt
        self.archivedAt = archivedAt
        self.referenceURL = referenceURL
    }

    var period: PlanPeriod? {
        get { periodRaw.flatMap(PlanPeriod.init(rawValue:)) }
        set { periodRaw = newValue?.rawValue }
    }

    var isArchived: Bool { archivedAt != nil }
    var isScheduled: Bool { period != nil }

    /// Whether this plan belongs to the period instance containing `date`.
    /// Normal plans repeat in every period of their type; random plans only in `cycleId`.
    func isVisible(in base: PlanPeriod, on date: Date, calendar: PlannerCalendar = .current) -> Bool {
        guard !isArchived, let period, period.basePeriod == base.basePeriod else { return false }
        guard period.isRandom else { return true }
        return cycleId == calendar.periodKey(period, on: date)
    }
}
