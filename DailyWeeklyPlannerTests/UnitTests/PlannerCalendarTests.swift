import XCTest
import SwiftData
@testable import DailyWeeklyPlanner

/// Written during the speed-first phase; not executed yet.
@MainActor
final class PlannerCalendarTests: XCTestCase {
    private let calendar = PlannerCalendar(timeZone: TimeZone(identifier: "Asia/Tokyo")!)

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        calendar.calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    func testPeriodKeysMatchWebFormat() {
        let wednesday = date(2026, 12, 9)
        XCTAssertEqual(calendar.periodKey(.daily, on: wednesday), "2026-12-09")
        XCTAssertEqual(calendar.periodKey(.weekly, on: wednesday), "2026-12-07")
        XCTAssertEqual(calendar.periodKey(.monthly, on: wednesday), "2026-12")
        XCTAssertEqual(calendar.periodKey(.yearly, on: wednesday), "2026")
        XCTAssertEqual(calendar.periodKey(.weeklyRandom, on: wednesday), "2026-12-07")
    }

    func testWeekStartsOnMondayForSunday() {
        XCTAssertEqual(calendar.periodKey(.weekly, on: date(2026, 12, 13)), "2026-12-07")
        XCTAssertEqual(calendar.periodKey(.weekly, on: date(2026, 12, 14)), "2026-12-14")
    }

    func testRandomBaseMapping() {
        XCTAssertEqual(PlanPeriod.dailyRandom.basePeriod, .daily)
        XCTAssertTrue(PlanPeriod.monthlyRandom.isRandom)
        XCTAssertFalse(PlanPeriod.yearly.isRandom)
    }

    func testRandomPlanVisibleOnlyInItsCycle() {
        let plan = TaskItem(title: "One-off", period: .dailyRandom, cycleId: "2026-12-09")
        XCTAssertTrue(plan.isVisible(in: .daily, on: date(2026, 12, 9), calendar: calendar))
        XCTAssertFalse(plan.isVisible(in: .daily, on: date(2026, 12, 10), calendar: calendar))
    }

    func testNormalPlanRepeatsEveryPeriod() {
        let plan = TaskItem(title: "Daily", period: .daily)
        XCTAssertTrue(plan.isVisible(in: .daily, on: date(2027, 1, 1), calendar: calendar))
        XCTAssertFalse(plan.isVisible(in: .weekly, on: date(2027, 1, 1), calendar: calendar))
    }

    func testCompletionIsPerPeriodInstance() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let repository = SwiftDataPlannerRepository(context: container.mainContext, calendar: calendar)
        var draft = PlanDraft()
        draft.title = "Read"
        let plan = try repository.create(draft, on: date(2026, 12, 9))

        try repository.toggleCompletion(of: plan, on: date(2026, 12, 9))
        let day1 = calendar.periodKey(.daily, on: date(2026, 12, 9))
        let day2 = calendar.periodKey(.daily, on: date(2026, 12, 10))
        let keys = try repository.completedKeys(periodKeys: [day1, day2])
        XCTAssertTrue(keys.contains(PlannerCalendar.completionKey(planID: plan.id, period: .daily, periodKey: day1)))
        XCTAssertFalse(keys.contains(PlannerCalendar.completionKey(planID: plan.id, period: .daily, periodKey: day2)))
    }

    func testDraftValidation() {
        var draft = PlanDraft()
        draft.title = "   "
        XCTAssertThrowsError(try draft.validated())
        draft.title = "ok"
        draft.referenceURL = "ftp://example.com"
        XCTAssertThrowsError(try draft.validated())
    }
}
