import Foundation
import SwiftData

/// Completion of one plan in one period instance.
/// `key` matches the Web completion key `planId|period|periodKey`.
@Model
final class PlanCompletion {
    @Attribute(.unique) var key: String
    var planID: UUID
    var periodRaw: String
    var periodKey: String
    var completedAt: Date
    var syncState: String = "pending"

    init(planID: UUID, period: PlanPeriod, periodKey: String, completedAt: Date = .now) {
        self.key = PlannerCalendar.completionKey(planID: planID, period: period, periodKey: periodKey)
        self.planID = planID
        self.periodRaw = period.rawValue
        self.periodKey = periodKey
        self.completedAt = completedAt
    }
}
