import XCTest

@MainActor
final class DeadlineCardsUITests: XCTestCase {
    func testShowsCardForEachDemoDeadline() {
        let app = launchApp()
        let cards = cards(in: app)
        XCTAssertTrue(cards.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(cards.count, 3)
        XCTAssertTrue(cards.element(boundBy: 0).label.contains("Final Project"))
        XCTAssertTrue(cards.element(boundBy: 0).label.contains("Urgent"))
    }

    func testCountdownUpdatesLive() {
        let app = launchApp()
        let card = cards(in: app).element(boundBy: 0)
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        let initialLabel = card.label
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", initialLabel), object: card)
        wait(for: [changed], timeout: 3)
    }

    func testUrgentFilterShowsOnlyUrgentDeadline() {
        let app = launchApp()
        app.buttons["filter-urgent"].tap()
        let cards = cards(in: app)
        XCTAssertEqual(cards.count, 1)
        XCTAssertTrue(cards.element(boundBy: 0).label.contains("Final Project"))
    }

    func testOverdueFilterShowsEmptyState() {
        let app = launchApp()
        app.buttons["filter-overdue"].tap()
        XCTAssertTrue(app.staticTexts["Nothing here"].waitForExistence(timeout: 2))
        XCTAssertEqual(cards(in: app).count, 0)
    }

    func testLatestFirstSortPutsLatestDeadlineOnTop() {
        let app = launchApp()
        app.buttons["sortMenu"].tap()
        app.buttons["Latest first"].tap()
        XCTAssertTrue(cards(in: app).element(boundBy: 0).label.contains("Team Presentation"))
    }

    func testTappingCardOpensEditor() {
        let app = launchApp()
        let card = cards(in: app).element(boundBy: 0)
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        XCTAssertTrue(app.staticTexts["Edit deadline"].waitForExistence(timeout: 2))
    }

    private func launchApp() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        return app
    }

    private func cards(in app: XCUIApplication) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(identifier: "deadlineCard")
    }
}
