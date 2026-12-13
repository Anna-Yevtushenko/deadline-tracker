import XCTest

@MainActor
final class SubtaskEditorUITests: XCTestCase {
    func testCreateToggleReopenAndDeleteSubtask() {
        let app = launchDetail()
        reveal(app.buttons["deadlineAddSubtask"], in: app)
        app.buttons["deadlineAddSubtask"].tap()
        XCTAssertTrue(app.staticTexts["subtaskEditorTitle"].waitForExistence(timeout: 5))
        let title = app.textFields["subtaskTitleField"]
        title.tap()
        title.typeText("Research")
        let hours = app.textFields["subtaskHoursField"]
        hours.tap()
        hours.typeText("4")
        app.buttons["subtaskEditorSave"].tap()
        waitForEditorDismissal(in: app)

        let toggle = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "subtaskToggle-")).firstMatch
        reveal(toggle, in: app)
        XCTAssertEqual(toggle.label, "Research")
        XCTAssertEqual(toggle.value as? String, "Not completed, 4 h")
        toggle.tap()
        XCTAssertEqual(toggle.value as? String, "Completed, 4 h")
        scrollToProgress(in: app)
        XCTAssertEqual(app.staticTexts["deadlineProgressPercentage"].label, "100%")
        XCTAssertEqual(app.staticTexts["deadlineRemainingHours"].label, "0 h")

        reveal(toggle, in: app)
        toggle.tap()
        XCTAssertEqual(toggle.value as? String, "Not completed, 4 h")
        scrollToProgress(in: app)
        XCTAssertEqual(app.staticTexts["deadlineProgressPercentage"].label, "0%")
        XCTAssertEqual(app.staticTexts["deadlineRemainingHours"].label, "4 h")

        let edit = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "subtaskEdit-")).firstMatch
        reveal(edit, in: app)
        edit.tap()
        XCTAssertTrue(app.staticTexts["subtaskEditorTitle"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["subtaskEditorTitle"].label, "Edit subtask")
        XCTAssertEqual(app.textFields["subtaskTitleField"].value as? String, "Research")
        XCTAssertEqual(app.textFields["subtaskHoursField"].value as? String, "4.0")
        app.buttons["subtaskEditorDelete"].tap()
        let alert = app.alerts["Delete subtask?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Delete"].tap()
        waitForEditorDismissal(in: app)
        XCTAssertTrue(app.staticTexts["deadlineEmptySubtasks"].waitForExistence(timeout: 5))
        XCTAssertFalse(toggle.exists)
    }

    func testInvalidInputAndCancelLeaveChecklistEmpty() {
        let app = launchDetail()
        let add = app.buttons["deadlineAddSubtask"]
        reveal(add, in: app)
        add.tap()
        XCTAssertTrue(app.staticTexts["subtaskEditorTitle"].waitForExistence(timeout: 5))
        let save = app.buttons["subtaskEditorSave"]
        save.tap()
        let error = app.descendants(matching: .any).matching(identifier: "subtaskValidationMessage").firstMatch
        XCTAssertTrue(error.waitForExistence(timeout: 5))
        let hours = app.textFields["subtaskHoursField"]
        hours.tap()
        hours.typeText("2")
        save.tap()
        let titleError = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Enter a subtask title.")).firstMatch
        XCTAssertTrue(titleError.waitForExistence(timeout: 5))
        app.buttons["subtaskEditorCancel"].tap()
        waitForEditorDismissal(in: app)
        XCTAssertTrue(app.staticTexts["deadlineEmptySubtasks"].waitForExistence(timeout: 5))
    }

    private func launchDetail() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "deadlineCard").firstMatch
        waitUntilHittable(card)
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.staticTexts["deadlineDetailTitle"].waitForExistence(timeout: 5))
        return app
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<5 {
            if element.exists && element.isHittable { return }
            app.swipeUp()
        }
        waitUntilHittable(element)
    }

    private func scrollToProgress(in app: XCUIApplication) {
        for _ in 0..<4 {
            if app.staticTexts["deadlineProgressPercentage"].isHittable && app.staticTexts["deadlineRemainingHours"].isHittable { return }
            app.swipeDown()
        }
        waitUntilHittable(app.staticTexts["deadlineProgressPercentage"])
    }

    private func waitForEditorDismissal(in app: XCUIApplication) {
        let dismissed = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"),
            object: app.staticTexts["subtaskEditorTitle"]
        )
        wait(for: [dismissed], timeout: 10)
    }

    private func waitUntilHittable(_ element: XCUIElement) {
        let ready = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == true AND hittable == true"), object: element
        )
        wait(for: [ready], timeout: 10)
    }
}
