import XCTest
@testable import DeadlineTracker

final class DeadlineValidatorTests: XCTestCase {
    func testWhitespaceOnlyTitleIsRejected() {
        XCTAssertThrowsError(try DeadlineValidator.validate(title: "  ", dueDate: .now.addingTimeInterval(60))) { error in
            XCTAssertEqual(error as? DeadlineValidationError, .emptyTitle)
        }
    }

    func testPastDateIsRejected() {
        XCTAssertThrowsError(try DeadlineValidator.validate(title: "Essay", dueDate: .now.addingTimeInterval(-1))) { error in
            XCTAssertEqual(error as? DeadlineValidationError, .dateInPast)
        }
    }

    func testTitleLongerThanEightyCharactersIsRejected() {
        XCTAssertThrowsError(try DeadlineValidator.validate(title: String(repeating: "a", count: 81), dueDate: .now.addingTimeInterval(60))) { error in
            XCTAssertEqual(error as? DeadlineValidationError, .titleTooLong)
        }
    }

    func testFutureDeadlineIsAccepted() {
        XCTAssertNoThrow(try DeadlineValidator.validate(title: "Essay", dueDate: .now.addingTimeInterval(60)))
    }

    func testInitializerTrimsInput() {
        let deadline = Deadline(title: "  Essay  ", notes: "  Draft  ", dueDate: .now.addingTimeInterval(60))
        XCTAssertEqual(deadline.title, "Essay")
        XCTAssertEqual(deadline.notes, "Draft")
    }
}
