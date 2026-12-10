import XCTest
import SwiftData
@testable import DailyWeeklyPlanner

final class TaskItemTests: XCTestCase {
    func testTaskItemInitializesWithPendingSyncState() {
        let task = TaskItem(title: "Prepare project skeleton")

        XCTAssertEqual(task.title, "Prepare project skeleton")
        XCTAssertFalse(task.isCompleted)
        XCTAssertEqual(task.syncState, "pending")
    }

    @MainActor
    func testAddTaskPersistsTrimmedTitleAndNotes() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let context = container.mainContext
        let viewModel = TaskViewModel(modelContext: context)

        try viewModel.addTask(title: "  Write weekly review  ", notes: "  Review completed work  ")

        let tasks = try context.fetch(FetchDescriptor<TaskItem>())
        XCTAssertEqual(tasks.count, 1)
        XCTAssertEqual(tasks.first?.title, "Write weekly review")
        XCTAssertEqual(tasks.first?.notes, "Review completed work")
        XCTAssertFalse(tasks.first?.isCompleted ?? true)
    }

    @MainActor
    func testAddTaskIgnoresEmptyTitle() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let context = container.mainContext
        let viewModel = TaskViewModel(modelContext: context)

        try viewModel.addTask(title: "  \n ", notes: "A note without a title")

        XCTAssertTrue(try context.fetch(FetchDescriptor<TaskItem>()).isEmpty)
    }

    @MainActor
    func testToggleCompletionPersistsCompletionAndPendingSyncState() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        let context = container.mainContext
        let task = TaskItem(title: "Finish local data connection")
        context.insert(task)
        try context.save()
        let viewModel = TaskViewModel(modelContext: context)

        try viewModel.toggleCompletion(for: task)

        XCTAssertTrue(task.isCompleted)
        XCTAssertEqual(task.syncState, "pending")
    }
}
