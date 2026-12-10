import Foundation

/// Plan period types. Raw values match the Web app (`PERIODS` in planner-domain.js).
enum PlanPeriod: String, CaseIterable, Codable, Identifiable, Sendable {
    case daily
    case dailyRandom = "daily_random"
    case weekly
    case weeklyRandom = "weekly_random"
    case monthly
    case monthlyRandom = "monthly_random"
    case yearly

    var id: String { rawValue }

    /// Base period used for period-key calculation (Web `RANDOM_BASE`).
    var basePeriod: PlanPeriod {
        switch self {
        case .dailyRandom: return .daily
        case .weeklyRandom: return .weekly
        case .monthlyRandom: return .monthly
        default: return self
        }
    }

    /// Random plans are only valid inside the period they were created in (`cycleId`).
    var isRandom: Bool { basePeriod != self }

    var displayName: String {
        switch self {
        case .daily: return "Daily"
        case .dailyRandom: return "Daily (one-off)"
        case .weekly: return "Weekly"
        case .weeklyRandom: return "Weekly (one-off)"
        case .monthly: return "Monthly"
        case .monthlyRandom: return "Monthly (one-off)"
        case .yearly: return "Yearly"
        }
    }

    /// Periods shown together in one planner view (base period + its random variant).
    static func periods(for base: PlanPeriod) -> [PlanPeriod] {
        allCases.filter { $0.basePeriod == base.basePeriod }
    }
}

/// Default plan categories, matching the Web app.
enum PlanCategory {
    static let defaults = ["学习", "生活", "健康", "财务", "兴趣", "未分类"]
    static let fallback = "未分类"
}

/// Field limits, matching Web `normalizePlan`.
enum PlanLimits {
    static let title = 100
    static let note = 500
    static let referenceURL = 2048
    static let priorityRange = 1...5
}
