import XCTest
import SwiftData
@testable import DailyWeeklyPlanner

/// Written during the speed-first phase; not executed yet.
@MainActor
final class PlannerListTests: XCTestCase {
    private func plan(_ title: String, priority: Int = 1, category: String = "学习", offset: TimeInterval) -> TaskItem {
        TaskItem(title: title, createdAt: Date(timeIntervalSince1970: offset), period: .daily, category: category, priority: priority)
    }

    func testPriorityDescPutsCompletedLast() {
        let a = plan("A", priority: 5, offset: 1)
        let b = plan("B", priority: 3, offset: 2)
        let c = plan("C", priority: 1, offset: 3)
        let options = PlanListOptions(sort: .priorityDesc)
        let result = options.sorted([c, b, a]) { $0.id == a.id }
        XCTAssertEqual(result.map(\.title), ["B", "C", "A"])
    }

    func testSearchMatchesTitleNotesAndLink() {
        let item = plan("Read", offset: 1)
        item.notes = "Chapter Two"
        item.referenceURL = "https://example.com/book"
        XCTAssertTrue(PlanListOptions(query: "chapter").matches(item))
        XCTAssertTrue(PlanListOptions(query: "EXAMPLE").matches(item))
        XCTAssertFalse(PlanListOptions(query: "missing").matches(item))
    }

    func testCategoryFilter() {
        let item = plan("Run", category: "健康", offset: 1)
        XCTAssertTrue(PlanListOptions(category: "健康").matches(item))
        XCTAssertFalse(PlanListOptions(category: "学习").matches(item))
    }

    func testCategoryRules() throws {
        XCTAssertThrowsError(try CategoryRules.validate("study", existing: ["Study"]))
        XCTAssertThrowsError(try CategoryRules.validate(String(repeating: "x", count: 31), existing: []))
        XCTAssertEqual(try CategoryRules.validate(" Study ", existing: ["Study"], replacing: "Study"), "Study")
    }

    func testDeleteCategoryMovesPlans() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let repository = SwiftDataPlannerRepository(context: container.mainContext)
        XCTAssertEqual(try repository.categories(), PlanCategory.defaults)
        var draft = PlanDraft()
        draft.title = "Jog"
        draft.category = "健康"
        let created = try repository.create(draft, on: .now)
        try repository.deleteCategory("健康", movingPlansTo: "生活")
        XCTAssertEqual(created.category, "生活")
        XCTAssertFalse(try repository.categories().contains("健康"))
    }
}
