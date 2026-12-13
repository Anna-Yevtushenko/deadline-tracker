import XCTest
@testable import DeadlineTracker

final class BurningDeadlineTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let hour: TimeInterval = 3_600
    private let day: TimeInterval = 86_400

    private func deadline(_ title: String, in seconds: TimeInterval, subtasks: [Subtask] = []) -> Deadline {
        Deadline(title: title, dueDate: now.addingTimeInterval(seconds), createdAt: now, subtasks: subtasks)
    }

    // MARK: - Which deadline is the most critical

    func testNoDeadlinesMeansNothingIsBurning() {
        XCTAssertNil(BurningDeadline.mostCritical(in: []))
    }

    func testPicksTheNearestDeadline() {
        let deadlines = [
            deadline("Week", in: 7 * day),
            deadline("Tomorrow", in: day),
            deadline("In three days", in: 3 * day)
        ]
        XCTAssertEqual(BurningDeadline.mostCritical(in: deadlines)?.title, "Tomorrow")
    }

    func testOverdueDeadlineComesBeforeUpcomingOne() {
        let deadlines = [deadline("Soon", in: hour), deadline("Missed", in: -2 * hour)]
        XCTAssertEqual(BurningDeadline.mostCritical(in: deadlines)?.title, "Missed")
    }

    func testDeadlineWithAllSubtasksDoneIsSkipped() {
        let done = deadline("Done", in: hour, subtasks: [Subtask(title: "Write", estimatedHours: 2, isCompleted: true)])
        let open = deadline("Open", in: 2 * day, subtasks: [Subtask(title: "Write", estimatedHours: 2)])
        XCTAssertEqual(BurningDeadline.mostCritical(in: [done, open])?.title, "Open")
        XCTAssertNil(BurningDeadline.mostCritical(in: [done]), "Only finished deadlines -> empty state")
    }

    func testDeadlineWithoutSubtasksCountsAsActive() {
        XCTAssertTrue(BurningDeadline.isActive(deadline("New", in: day)))
    }

    // MARK: - Up next

    func testUpNextSkipsTheBurningDeadlineAndKeepsDateOrder() {
        let deadlines = [
            deadline("Fourth", in: 9 * day),
            deadline("First", in: hour),
            deadline("Third", in: 5 * day),
            deadline("Second", in: 2 * day)
        ]
        XCTAssertEqual(BurningDeadline.upNext(in: deadlines).map(\.title), ["Second", "Third", "Fourth"])
    }

    func testUpNextIsLimitedAndSkipsFinishedDeadlines() {
        let done = deadline("Done", in: 2 * hour, subtasks: [Subtask(title: "A", estimatedHours: 1, isCompleted: true)])
        let deadlines = [done] + (1...6).map { deadline("D\($0)", in: Double($0) * day) }
        XCTAssertEqual(BurningDeadline.upNext(in: deadlines).map(\.title), ["D2", "D3", "D4"])
        XCTAssertEqual(BurningDeadline.upNext(in: deadlines, limit: 1).map(\.title), ["D2"])
        XCTAssertTrue(BurningDeadline.upNext(in: [deadline("Only", in: day)]).isEmpty)
    }

    // MARK: - Badge count

    func testBurningCountIncludesOverdueAndNext24Hours() {
        let deadlines = [
            deadline("Overdue", in: -hour),
            deadline("Tonight", in: 5 * hour),
            deadline("Exactly 24h", in: day),
            deadline("Later", in: 2 * day),
            deadline("Done", in: hour, subtasks: [Subtask(title: "A", estimatedHours: 1, isCompleted: true)])
        ]
        XCTAssertEqual(BurningDeadline.burningCount(in: deadlines, now: now), 3)
        XCTAssertEqual(BurningDeadline.burningCount(in: [], now: now), 0)
    }

    func testBurningCountChangesWithTime() {
        let deadlines = [deadline("Exam", in: 2 * day)]
        XCTAssertEqual(BurningDeadline.burningCount(in: deadlines, now: now), 0)
        // A day and a bit later the exam is inside the 24-hour window.
        XCTAssertEqual(BurningDeadline.burningCount(in: deadlines, now: now.addingTimeInterval(day + hour)), 1)
    }

    // MARK: - What to do now

    func testAdviceStartsWithFirstUnfinishedSubtask() {
        let item = deadline("Project", in: 2 * day, subtasks: [
            Subtask(title: "Research", estimatedHours: 2, isCompleted: true),
            Subtask(title: "Code", estimatedHours: 3),
            Subtask(title: "Test", estimatedHours: 1)
        ])
        let advice = FocusAdvice(deadline: item, now: now)
        XCTAssertEqual(advice.nextSubtask?.title, "Code")
        XCTAssertEqual(advice.headline, "Due in the next few days")
        // 4 open hours over 2 days = 2 h per day.
        XCTAssertEqual(advice.message, "Start with \u{201C}Code\u{201D} (3 h). Plan 2 h per day to finish on time.")
    }

    func testAdviceForUrgentDeadlineWithoutSubtasks() {
        let advice = FocusAdvice(deadline: deadline("Essay", in: 5 * hour), now: now)
        XCTAssertNil(advice.nextSubtask)
        XCTAssertEqual(advice.headline, "Due within 24 hours")
        XCTAssertEqual(advice.message, "Split this deadline into subtasks so you know where to start.")
    }

    func testAdviceForOverdueDeadline() {
        let item = deadline("Report", in: -hour, subtasks: [Subtask(title: "Write", estimatedHours: 2)])
        let advice = FocusAdvice(deadline: item, now: now)
        XCTAssertEqual(advice.headline, "Overdue — act now")
        XCTAssertEqual(advice.message, "The deadline has passed. Finish what is left or move the date.")
        XCTAssertEqual(advice.nextSubtask?.title, "Write")
    }

    func testAdviceWhenFarAway() {
        let advice = FocusAdvice(deadline: deadline("Exam", in: 10 * day), now: now)
        XCTAssertEqual(advice.headline, "Nothing is on fire")
    }

    func testHoursTextShowsAtMostOneDecimal() {
        XCTAssertEqual(FocusAdvice.hoursText(1), "1 h")
        XCTAssertEqual(FocusAdvice.hoursText(1.5), "1.5 h")
        XCTAssertEqual(FocusAdvice.hoursText(2.34), "2.3 h")
    }
}
