import XCTest

final class DailyWeeklyPlannerUITests: XCTestCase {
    func testAppLaunches() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.navigationBars["Tasks"].waitForExistence(timeout: 5))
    }
}
