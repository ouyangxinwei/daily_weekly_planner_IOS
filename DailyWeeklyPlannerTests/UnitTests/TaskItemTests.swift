import XCTest
@testable import DailyWeeklyPlanner

final class TaskItemTests: XCTestCase {
    func testTaskItemInitializesWithPendingSyncState() {
        let task = TaskItem(title: "Prepare project skeleton")

        XCTAssertEqual(task.title, "Prepare project skeleton")
        XCTAssertFalse(task.isCompleted)
        XCTAssertEqual(task.syncState, "pending")
    }
}
