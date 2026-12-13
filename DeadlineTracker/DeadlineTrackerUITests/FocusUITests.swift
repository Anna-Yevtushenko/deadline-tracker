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

    private func focusTab(in app: XCUIApplication) -> XCUIElement {
        let tab = app.buttons["Focus"]
        XCTAssertTrue(tab.waitForExistence(timeout: 5))
        return tab
    }

    private func waitUntilGone(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 5), .completed, file: file, line: line)
    }

    func testFocusShowsMostCriticalDemoDeadline() {
        let app = launchApp()
        focusTab(in: app).tap()

        // Demo data: "Final Project" is due in 1 day, the others in 3 and 7 days.
        let card = app.descendants(matching: .any)["focusDeadlineCard"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("Final Project"), card.label)

        XCTAssertEqual(app.staticTexts["focusHeadline"].label, "Due within 24 hours")
        XCTAssertEqual(app.staticTexts["focusAdvice"].label,
                       "Split this deadline into subtasks so you know where to start.")
    }

    func testUpNextListsTheOtherDemoDeadlinesInOrder() {
        let app = launchApp()
        focusTab(in: app).tap()

        let rows = app.buttons.matching(identifier: "focusUpNextRow")
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(rows.count, 2)
        XCTAssertTrue(rows.element(boundBy: 0).label.hasPrefix("iOS App"), rows.element(boundBy: 0).label)
        XCTAssertTrue(rows.element(boundBy: 1).label.hasPrefix("Team Presentation"), rows.element(boundBy: 1).label)

        rows.element(boundBy: 0).tap()
        let title = app.staticTexts["deadlineDetailTitle"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "iOS App")
    }

    func testFocusTabShowsBurningBadge() {
        let app = launchApp()
        // Only "Final Project" is due within 24 hours, and the badge is visible from the Deadlines tab.
        XCTAssertEqual(focusTab(in: app).value as? String, "1 burning")
    }

    func testOpenDeadlineShowsDetails() {
        let app = launchApp()
        focusTab(in: app).tap()

        let open = app.buttons["focusOpenDeadline"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        open.tap()

        let title = app.staticTexts["deadlineDetailTitle"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "Final Project")
    }

    /// Deletes the three demo deadlines one by one from the Focus screen.
    /// After each delete Focus moves on to the next deadline; at the end it shows the empty state.
    func testDeletingAllDeadlinesShowsEmptyState() {
        let app = launchApp()
        focusTab(in: app).tap()

        for _ in 0..<3 {
            let open = app.buttons["focusOpenDeadline"]
            XCTAssertTrue(open.waitForExistence(timeout: 5))
            open.tap()

            let edit = app.buttons["deadlineDetailEdit"]
            XCTAssertTrue(edit.waitForExistence(timeout: 5))
            edit.tap()

            let delete = app.buttons["Delete deadline"]
            XCTAssertTrue(delete.waitForExistence(timeout: 5))
            for _ in 0..<3 where !delete.isHittable { app.swipeUp() }
            delete.tap()
            waitUntilGone(app.staticTexts["deadlineDetailTitle"])
        }

        XCTAssertTrue(app.staticTexts["Nothing is burning"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["focusOpenDeadline"].exists)
        XCTAssertEqual((focusTab(in: app).value as? String) ?? "", "", "No badge when nothing is burning")
    }
}
