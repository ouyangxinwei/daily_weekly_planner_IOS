import XCTest
import SwiftData
@testable import DailyWeeklyPlanner

/// Written during the speed-first phase; not executed yet.
@MainActor
final class GlobalSearchTests: XCTestCase {
    func testSearchesPlansAndModulesSkippingArchivedAndExpired() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let context = container.mainContext
        context.insert(TaskItem(title: "Read book", period: .daily))
        context.insert(TaskItem(title: "Read old one-off", period: .dailyRandom, cycleId: "2000-01-01"))
        let archived = TaskItem(title: "Read archived", period: .weekly)
        archived.archivedAt = .now
        context.insert(archived)
        context.insert(ModuleItem(module: .organize, title: "Bookshelf", notes: "read later", category: "书籍"))
        context.insert(ModuleItem(module: .work, title: "Unrelated", category: "其他"))
        try context.save()

        let results = try GlobalSearch.search("READ", in: context)
        XCTAssertEqual(results.plans.map(\.title), ["Read book"])
        XCTAssertEqual(results.modules.map(\.module), [.organize])
        XCTAssertEqual(results.count, 2)
    }

    func testMemoSourceLabel() {
        let item = ModuleItem(module: .memo, title: "x", category: "其他")
        item.memoSourceModule = "plan"
        item.memoSourcePeriod = "weekly"
        XCTAssertEqual(item.memoSourceLabel, "From Plan · Weekly")
    }
}
