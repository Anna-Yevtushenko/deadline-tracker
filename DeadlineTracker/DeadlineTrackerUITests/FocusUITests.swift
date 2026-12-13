import XCTest

@MainActor
final class FocusUITests: XCTestCase {
    private func launchApp() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchEnvironment["DEADLINE_UI_TEST_SUITE"] = "DeadlineTrackerFocusUITests"
        app.launch()
        return app
    }

    private func openFocusTab(in app: XCUIApplication) {
        let tab = app.buttons["Focus"]
        XCTAssertTrue(tab.waitForExistence(timeout: 5))
        tab.tap()
    }

    func testFocusShowsMostCriticalDemoDeadline() {
        let app = launchApp()
        openFocusTab(in: app)

        // Demo data: "Final Project" is due in 1 day, the others in 3 and 7 days.
        let card = app.descendants(matching: .any)["focusDeadlineCard"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("Final Project"), card.label)

        XCTAssertEqual(app.staticTexts["focusHeadline"].label, "Due within 24 hours")
        XCTAssertEqual(app.staticTexts["focusAdvice"].label,
                       "Split this deadline into subtasks so you know where to start.")
    }

    func testOpenDeadlineShowsDetails() {
        let app = launchApp()
        openFocusTab(in: app)

        let open = app.buttons["focusOpenDeadline"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        open.tap()

        let title = app.staticTexts["deadlineDetailTitle"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "Final Project")
    }
}
