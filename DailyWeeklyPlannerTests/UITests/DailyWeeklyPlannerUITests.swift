import XCTest

final class DailyWeeklyPlannerUITests: XCTestCase {
    func testAppLaunches() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.navigationBars["Planner"].waitForExistence(timeout: 5))
    }
}
