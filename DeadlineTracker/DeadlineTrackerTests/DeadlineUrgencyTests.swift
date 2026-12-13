import XCTest
@testable import DeadlineTracker

final class DeadlineUrgencyTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testPastAndExactDueDateAreOverdue() {
        XCTAssertEqual(DeadlineUrgency(dueDate: now.addingTimeInterval(-60), now: now), .overdue)
        XCTAssertEqual(DeadlineUrgency(dueDate: now, now: now), .overdue)
    }

    func testNextTwentyFourHoursAreCritical() {
        XCTAssertEqual(DeadlineUrgency(dueDate: now.addingTimeInterval(1), now: now), .critical)
        XCTAssertEqual(DeadlineUrgency(dueDate: now.addingTimeInterval(86_400), now: now), .critical)
    }

    func testOneToThreeDaysAreSoon() {
        XCTAssertEqual(DeadlineUrgency(dueDate: now.addingTimeInterval(86_401), now: now), .soon)
        XCTAssertEqual(DeadlineUrgency(dueDate: now.addingTimeInterval(259_200), now: now), .soon)
    }

    func testMoreThanThreeDaysIsOnTrack() {
        XCTAssertEqual(DeadlineUrgency(dueDate: now.addingTimeInterval(259_201), now: now), .onTrack)
    }

    func testUrgencyIsOrderedFromMostToLeastPressing() {
        XCTAssertEqual(DeadlineUrgency.allCases.sorted(), [.overdue, .critical, .soon, .onTrack])
    }

    func testStatusFiltersMatchExpectedUrgencies() {
        XCTAssertTrue(DeadlineUrgency.allCases.allSatisfy(DeadlineStatusFilter.all.matches))
        XCTAssertEqual(DeadlineUrgency.allCases.filter(DeadlineStatusFilter.urgent.matches), [.critical])
        XCTAssertEqual(DeadlineUrgency.allCases.filter(DeadlineStatusFilter.upcoming.matches), [.soon, .onTrack])
        XCTAssertEqual(DeadlineUrgency.allCases.filter(DeadlineStatusFilter.overdue.matches), [.overdue])
    }
}
