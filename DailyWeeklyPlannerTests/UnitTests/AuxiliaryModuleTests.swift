import XCTest
import SwiftData
@testable import DailyWeeklyPlanner

/// Written during the speed-first phase; not executed yet.
@MainActor
final class AuxiliaryModuleTests: XCTestCase {
    func testDiaryTagsAndValidation() throws {
        XCTAssertEqual(DiaryRules.tags(from: "swift，ios, swift  ui a b c"), ["swift", "ios", "ui", "a", "b"])
        XCTAssertThrowsError(try DiaryRules.validate(title: " ", duration: ""))
        XCTAssertThrowsError(try DiaryRules.validate(title: "x", duration: "1441"))
        XCTAssertEqual(try DiaryRules.validate(title: "x", duration: "30").duration, 30)
    }

    func testDiaryWeekAndSearch() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let repository = DiaryRepository(context: container.mainContext)
        var draft = DiaryDraft()
        draft.title = "SwiftData migration"
        draft.category = .tech
        draft.tagsText = "ios"
        try repository.save(draft, editing: nil)
        let key = PlannerCalendar.current.dayKey(draft.date)
        XCTAssertEqual(try repository.entries(dayKeys: [key]).count, 1)
        XCTAssertEqual(try repository.search("IOS", category: .tech).count, 1)
        XCTAssertEqual(try repository.search("ios", category: .life).count, 0)
    }

    func testAIToolsSeedAndMergeImport() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let repository = AIToolRepository(context: container.mainContext)
        XCTAssertEqual(try repository.tools().count, AIToolDefaults.seeds.count)
        let json = """
        {"format":"planner-ai-work-management-backup","formatVersion":1,"data":{"schemaVersion":2,
         "categories":["代码开发","新分类"],
         "tools":[{"id":"claude","shortName":"Claude","url":"https://claude.ai/","rating":5},
                  {"id":"new-tool","shortName":"New","url":"https://example.com/","rating":null}]}}
        """
        let incoming = try repository.parseBackup(Data(json.utf8))
        XCTAssertEqual(incoming.newCount, 1)
        XCTAssertEqual(incoming.updatedCount, 1)
        try repository.merge(incoming)
        let tools = try repository.tools()
        XCTAssertEqual(tools.count, AIToolDefaults.seeds.count + 1)
        XCTAssertEqual(tools.first { $0.toolID == "claude" }?.rating, 5)
        XCTAssertTrue(try repository.categories().contains("新分类"))
    }

    func testAIToolRejectsInvalidRating() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let repository = AIToolRepository(context: container.mainContext)
        let json = #"{"schemaVersion":2,"categories":[],"tools":[{"id":"x","shortName":"X","url":"https://x.com","rating":9}]}"#
        XCTAssertThrowsError(try repository.parseBackup(Data(json.utf8)))
    }
}
