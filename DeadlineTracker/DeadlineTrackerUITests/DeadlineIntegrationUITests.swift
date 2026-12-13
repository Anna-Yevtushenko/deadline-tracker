import XCTest

@MainActor
final class DeadlineIntegrationUITests: XCTestCase {
    func testSubtaskSurvivesDeadlineEditAndAppRelaunch() {
        let app = launchApp()
        openDeadline(containing: "Final Project", in: app)
        let add = app.buttons["deadlineAddSubtask"]
        reveal(add, in: app)
        add.tap()
        XCTAssertTrue(app.staticTexts["subtaskEditorTitle"].waitForExistence(timeout: 5))
        let title = app.textFields["subtaskTitleField"]
        title.tap()
        title.typeText("Integration task")
        let hours = app.textFields["subtaskHoursField"]
        hours.tap()
        hours.typeText("4")
        app.buttons["subtaskEditorSave"].tap()
        waitUntilGone(app.staticTexts["subtaskEditorTitle"])

        let toggle = subtask(in: app)
        reveal(toggle, in: app)
        let subtaskID = toggle.identifier
        toggle.tap()
        waitForValue("Completed, 4 h", of: toggle)

        let edit = app.buttons["deadlineDetailEdit"]
        reveal(edit, in: app, upwards: false)
        edit.tap()
        let editor = app.staticTexts["Edit deadline"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        let deadlineTitleField = app.textFields.firstMatch
        XCTAssertTrue(deadlineTitleField.waitForExistence(timeout: 5))
        XCTAssertEqual(deadlineTitleField.value as? String, "Final Project")
        deadlineTitleField.tap()
        deadlineTitleField.typeText(" Updated")
        let updatedTitle = (deadlineTitleField.value as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        XCTAssertTrue(updatedTitle.contains("Updated"))
        XCTAssertNotEqual(updatedTitle, "Final Project")
        app.buttons["Save"].tap()
        waitUntilGone(editor)
        waitForLabel(updatedTitle, of: app.staticTexts["deadlineDetailTitle"])
        reveal(toggle, in: app)
        XCTAssertEqual(toggle.identifier, subtaskID)
        waitForValue("Completed, 4 h", of: toggle)

        let back = app.buttons["deadlineDetailBack"]
        reveal(back, in: app, upwards: false)
        back.tap()
        waitUntilGone(app.staticTexts["deadlineDetailTitle"])
        openDeadline(containing: updatedTitle, in: app)
        reveal(subtask(in: app), in: app)
        waitForValue("Completed, 4 h", of: subtask(in: app))

        app.terminate()
        app.launchArguments.append("-ui-testing-preserve-data")
        app.launch()
        openDeadline(containing: updatedTitle, in: app)
        let restored = subtask(in: app)
        reveal(restored, in: app)
        XCTAssertEqual(restored.identifier, subtaskID)
        waitForValue("Completed, 4 h", of: restored)
        reveal(app.staticTexts["deadlineProgressPercentage"], in: app, upwards: false)
        waitForLabel("100%", of: app.staticTexts["deadlineProgressPercentage"])
        waitForLabel("0 h", of: app.staticTexts["deadlineRemainingHours"])
    }

    func testDeletingDeadlineFromDetailReturnsToList() {
        let app = launchApp()
        openDeadline(containing: "Final Project", in: app)
        app.buttons["deadlineDetailEdit"].tap()
        XCTAssertTrue(app.staticTexts["Edit deadline"].waitForExistence(timeout: 5))
        let delete = app.buttons["Delete deadline"]
        reveal(delete, in: app)
        delete.tap()
        waitUntilGone(app.staticTexts["Edit deadline"])
        waitUntilGone(app.staticTexts["deadlineDetailTitle"])
        let cards = app.descendants(matching: .any).matching(identifier: "deadlineCard")
        let remaining = cards.matching(NSPredicate(format: "label BEGINSWITH %@", "iOS App")).firstMatch
        waitUntilHittable(remaining)
        XCTAssertEqual(cards.count, 2)
        XCTAssertFalse(cards.matching(NSPredicate(format: "label BEGINSWITH %@", "Final Project")).firstMatch.exists)
    }

    private func launchApp() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchEnvironment["DEADLINE_UI_TEST_SUITE"] = "DeadlineTrackerIntegrationUITests"
        app.launch()
        return app
    }

    private func openDeadline(containing title: String, in app: XCUIApplication) {
        let card = app.descendants(matching: .any).matching(identifier: "deadlineCard")
            .matching(NSPredicate(format: "label BEGINSWITH %@", title + ",")).firstMatch
        waitUntilHittable(card)
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        waitForLabel(title, of: app.staticTexts["deadlineDetailTitle"])
    }

    private func subtask(in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "subtaskToggle-")).firstMatch
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication, upwards: Bool = true) {
        for _ in 0..<5 {
            if element.exists && element.isHittable { return }
            if upwards { app.swipeUp() } else { app.swipeDown() }
        }
        waitUntilHittable(element)
    }

    private func waitUntilHittable(_ element: XCUIElement) {
        waitFor(NSPredicate(format: "exists == true AND hittable == true"), on: element)
    }

    private func waitUntilGone(_ element: XCUIElement) {
        waitFor(NSPredicate(format: "exists == false"), on: element)
    }

    private func waitForLabel(_ label: String, of element: XCUIElement) {
        waitFor(NSPredicate(format: "exists == true AND label == %@", label), on: element)
    }

    private func waitForValue(_ value: String, of element: XCUIElement) {
        waitFor(NSPredicate(format: "exists == true AND value == %@", value), on: element)
    }

    private func waitFor(_ predicate: NSPredicate, on element: XCUIElement) {
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        wait(for: [expectation], timeout: 10)
    }
}
