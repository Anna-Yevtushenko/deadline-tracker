import XCTest
@testable import DeadlineTracker

final class DeadlineCountdownTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testSplitsRemainingTimeIntoComponents() {
        let interval: TimeInterval = 183_845
        let dueDate = now.addingTimeInterval(interval)
        let countdown = DeadlineCountdown(dueDate: dueDate, now: now)
        XCTAssertEqual([countdown.days, countdown.hours, countdown.minutes, countdown.seconds], [2, 3, 4, 5])
        XCTAssertFalse(countdown.isOverdue)
        XCTAssertEqual(countdown.text, "2d 03:04:05")
        XCTAssertEqual(countdown.caption, "Time left")
    }

    func testUnderOneDayHidesDayComponent() {
        XCTAssertEqual(DeadlineCountdown(dueDate: now.addingTimeInterval(3_725), now: now).text, "01:02:05")
    }

    func testFractionalSecondsRoundDown() {
        XCTAssertEqual(DeadlineCountdown(dueDate: now.addingTimeInterval(59.9), now: now).text, "00:00:59")
    }

    func testOverdueCountsTimeSinceDueDate() {
        let countdown = DeadlineCountdown(dueDate: now.addingTimeInterval(-90_061), now: now)
        XCTAssertTrue(countdown.isOverdue)
        XCTAssertEqual(countdown.text, "1d 01:01:01")
        XCTAssertEqual(countdown.caption, "Overdue by")
    }

    func testCountdownTicksEverySecond() {
        let dueDate = now.addingTimeInterval(10)
        XCTAssertEqual(DeadlineCountdown(dueDate: dueDate, now: now).seconds, 10)
        XCTAssertEqual(DeadlineCountdown(dueDate: dueDate, now: now.addingTimeInterval(1)).seconds, 9)
    }

    func testCardViewModelCombinesUrgencyAndCountdown() {
        let deadline = Deadline(title: "Essay", notes: "Draft", dueDate: now.addingTimeInterval(3_600))
        let card = DeadlineCardViewModel(deadline: deadline, now: now)
        XCTAssertEqual(card.id, deadline.id)
        XCTAssertEqual(card.urgency, .critical)
        XCTAssertEqual(card.countdown.text, "01:00:00")
        XCTAssertEqual(card.accessibilityLabel, "Essay, Urgent, Time left 01:00:00")
    }
}
