import XCTest
import SwiftData
@testable import DailyWeeklyPlanner

/// Written during the speed-first phase; not executed yet.
@MainActor
final class ModuleRepositoryTests: XCTestCase {
    private func repository(_ module: WorkspaceModule, container: ModelContainer) -> SwiftDataModuleRepository {
        SwiftDataModuleRepository(module: module, context: container.mainContext)
    }

    func testModulesAreIsolated() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let work = repository(.work, container: container)
        let memo = repository(.memo, container: container)
        var draft = ModuleItemDraft(category: "会议")
        draft.title = "Weekly sync"
        try work.create(draft)
        XCTAssertEqual(try work.items(archived: false).count, 1)
        XCTAssertEqual(try memo.items(archived: false).count, 0)
        XCTAssertEqual(try work.categories(), WorkspaceModule.work.defaultCategories)
        XCTAssertEqual(try memo.categories(), WorkspaceModule.memo.defaultCategories)
    }

    func testCompletionKeysMatchWeb() {
        let id = UUID()
        let key = WorkspaceModule.work.completionKey(itemID: id, on: .now)
        XCTAssertEqual(key, "\(id.uuidString.lowercased())|work")
        let organize = WorkspaceModule.organize.completionKey(itemID: id, on: .now)
        XCTAssertTrue(organize.hasPrefix("\(id.uuidString.lowercased())|daily|"))
    }

    func testToggleCompletionSetsStatus() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let work = repository(.work, container: container)
        var draft = ModuleItemDraft(category: "其他")
        draft.title = "Report"
        let item = try work.create(draft)
        try work.toggleCompletion(of: item, on: .now)
        XCTAssertTrue(item.isCompleted(on: .now))
        XCTAssertEqual(item.status, .done)
        try work.toggleCompletion(of: item, on: .now)
        XCTAssertFalse(item.isCompleted(on: .now))
        XCTAssertEqual(item.status, .pending)
    }

    func testClearCompletedOnlyRemovesCompleted() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let future = repository(.future, container: container)
        var a = ModuleItemDraft(category: "短期目标"); a.title = "A"
        var b = ModuleItemDraft(category: "短期目标"); b.title = "B"
        let first = try future.create(a)
        try future.create(b)
        try future.toggleCompletion(of: first, on: .now)
        XCTAssertEqual(try future.clearCompleted(on: .now), 1)
        XCTAssertEqual(try future.items(archived: false).map(\.title), ["B"])
    }
}
