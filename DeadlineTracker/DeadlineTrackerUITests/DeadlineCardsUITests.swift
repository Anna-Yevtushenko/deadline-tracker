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
        let firstCard = cards(in: app).element(boundBy: 0)
        waitUntilHittable(firstCard)
        XCTAssertTrue(firstCard.label.contains("Final Project"))
        let sortMenu = app.buttons["sortMenu"]
        waitUntilHittable(sortMenu)
        sortMenu.tap()
        let latestFirst = app.buttons["Latest first"]
        waitUntilHittable(latestFirst)
        latestFirst.tap()
        let sorted = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == true AND label CONTAINS %@", "Team Presentation"),
            object: firstCard
        )
        wait(for: [sorted], timeout: 10)
        XCTAssertTrue(firstCard.label.contains("Team Presentation"))
    }

    func testTappingCardOpensDetailAndEditor() {
        let app = launchApp()
        let card = cards(in: app).element(boundBy: 0)
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        XCTAssertTrue(app.staticTexts["deadlineDetailTitle"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["deadlineDetailTitle"].label, "Final Project")
        app.buttons["deadlineDetailEdit"].tap()
        XCTAssertTrue(app.staticTexts["Edit deadline"].waitForExistence(timeout: 5))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.staticTexts["deadlineDetailTitle"].waitForExistence(timeout: 5))
    }

    func testDetailShowsEmptySubtasksAndReturnsToList() {
        let app = launchApp()
        let card = cards(in: app).element(boundBy: 0)
        waitUntilHittable(card)
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let detailTitle = app.staticTexts["deadlineDetailTitle"]
        XCTAssertTrue(detailTitle.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["deadlineEmptySubtasks"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["deadlineProgressPercentage"].exists)
        XCTAssertEqual(app.staticTexts["deadlineRemainingHours"].label, "0 h")
        XCTAssertEqual(app.staticTexts["deadlineHoursPerDay"].label, "0 h")
        let backButton = app.buttons["deadlineDetailBack"]
        waitUntilHittable(backButton)
        backButton.tap()
        let dismissed = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"), object: detailTitle
        )
        wait(for: [dismissed], timeout: 10)
        waitUntilHittable(cards(in: app).firstMatch)
    }

    private func waitUntilHittable(_ element: XCUIElement) {
        let ready = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == true AND hittable == true"), object: element
        )
        wait(for: [ready], timeout: 10)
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
