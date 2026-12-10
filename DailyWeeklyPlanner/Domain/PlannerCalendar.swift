import Foundation

/// Calendar rules shared by the planner. Weeks start on Monday; keys use local time,
/// matching Web `periodKey`: daily `yyyy-MM-dd`, weekly = Monday `yyyy-MM-dd`,
/// monthly `yyyy-MM`, yearly `yyyy`.
struct PlannerCalendar: Sendable {
    let calendar: Calendar

    init(timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        calendar.timeZone = timeZone
        calendar.locale = Locale(identifier: "en_US_POSIX")
        self.calendar = calendar
    }

    static let current = PlannerCalendar()

    func periodKey(_ period: PlanPeriod, on date: Date) -> String {
        switch period.basePeriod {
        case .weekly:
            return dayKey(startOfWeek(for: date))
        case .monthly:
            let c = calendar.dateComponents([.year, .month], from: date)
            return String(format: "%04d-%02d", c.year ?? 0, c.month ?? 0)
        case .yearly:
            return String(format: "%04d", calendar.component(.year, from: date))
        default:
            return dayKey(date)
        }
    }

    func dayKey(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    func startOfWeek(for date: Date) -> Date {
        let day = calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: day)
        let offset = (weekday - calendar.firstWeekday + 7) % 7
        return calendar.date(byAdding: .day, value: -offset, to: day) ?? day
    }

    func weekDates(containing date: Date) -> [Date] {
        let start = startOfWeek(for: date)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    /// Date interval of the period that contains `date`.
    func interval(of period: PlanPeriod, containing date: Date) -> DateInterval {
        let component: Calendar.Component
        switch period.basePeriod {
        case .weekly:
            let start = startOfWeek(for: date)
            let end = calendar.date(byAdding: .day, value: 7, to: start) ?? start
            return DateInterval(start: start, end: end)
        case .monthly: component = .month
        case .yearly: component = .year
        default: component = .day
        }
        return calendar.dateInterval(of: component, for: date)
            ?? DateInterval(start: calendar.startOfDay(for: date), duration: 86_400)
    }

    /// Moves `date` by `value` units of the period's base component.
    func shift(_ date: Date, by value: Int, period: PlanPeriod) -> Date {
        let component: Calendar.Component
        var amount = value
        switch period.basePeriod {
        case .weekly: component = .day; amount = value * 7
        case .monthly: component = .month
        case .yearly: component = .year
        default: component = .day
        }
        return calendar.date(byAdding: component, value: amount, to: date) ?? date
    }

    /// Completion key, matching Web `${plan.id}|${plan.period}|${periodKey}`.
    static func completionKey(planID: UUID, period: PlanPeriod, periodKey: String) -> String {
        "\(planID.uuidString.lowercased())|\(period.rawValue)|\(periodKey)"
    }
}
