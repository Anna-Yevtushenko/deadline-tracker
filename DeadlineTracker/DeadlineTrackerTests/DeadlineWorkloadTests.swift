import XCTest
@testable import DeadlineTracker

final class DeadlineWorkloadTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func workload(_ subtasks: [Subtask], seconds: TimeInterval = 345_600) -> DeadlineWorkload {
        let deadline = Deadline(title: "Project", dueDate: now.addingTimeInterval(seconds), subtasks: subtasks)
        return DeadlineWorkload(deadline: deadline, now: now)
    }

    func testEmptyChecklistHasZeroProgressAndWorkload() {
        let result = workload([])
        XCTAssertEqual(result.totalCount, 0)
        XCTAssertEqual(result.completedCount, 0)
        XCTAssertEqual(result.progress, 0)
        XCTAssertEqual(result.progressPercentage, 0)
        XCTAssertEqual(result.remainingHours, 0)
        XCTAssertEqual(result.hoursPerDay, 0)
        XCTAssertFalse(result.isOverdue)
    }

    func testPartialCompletionCalculatesProgressAndDailyWorkload() throws {
        let result = workload([
            Subtask(title: "Research", estimatedHours: 2, isCompleted: true),
            Subtask(title: "Plan", estimatedHours: 3, isCompleted: true),
            Subtask(title: "Implement", estimatedHours: 6),
            Subtask(title: "Test", estimatedHours: 4),
            Subtask(title: "Present", estimatedHours: 2)
        ])
        XCTAssertEqual(result.totalCount, 5)
        XCTAssertEqual(result.completedCount, 2)
        XCTAssertEqual(result.progress, 0.4, accuracy: 0.0001)
        XCTAssertEqual(result.progressPercentage, 40, accuracy: 0.0001)
        XCTAssertEqual(result.remainingHours, 12)
        XCTAssertEqual(result.remainingDays, 4)
        XCTAssertEqual(try XCTUnwrap(result.hoursPerDay), 3, accuracy: 0.0001)
    }

    func testProgressIsCountBasedNotHourWeighted() {
        let result = workload([
            Subtask(title: "Large", estimatedHours: 10, isCompleted: true),
            Subtask(title: "Small", estimatedHours: 1)
        ])
        XCTAssertEqual(result.progressPercentage, 50)
        XCTAssertEqual(result.remainingHours, 1)
    }

    func testAllCompletedRequiresNoFurtherWork() {
        let result = workload([Subtask(title: "Done", estimatedHours: 2.5, isCompleted: true)])
        XCTAssertEqual(result.progressPercentage, 100)
        XCTAssertEqual(result.remainingHours, 0)
        XCTAssertEqual(result.hoursPerDay, 0)
    }

    func testLessThanOneDayUsesOneDay() {
        let result = workload([Subtask(title: "Write", estimatedHours: 2.5)], seconds: 3_600)
        XCTAssertEqual(result.remainingDays, 1)
        XCTAssertEqual(result.hoursPerDay, 2.5)
    }

    func testPartialDayRoundsUpAndKeepsFractionalHours() throws {
        let result = workload([Subtask(title: "Write", estimatedHours: 2.5)], seconds: 86_401)
        XCTAssertEqual(result.remainingDays, 2)
        XCTAssertEqual(try XCTUnwrap(result.hoursPerDay), 1.25, accuracy: 0.0001)
    }

    func testOverdueUnfinishedDeadlineHasNoDailyEstimate() {
        let result = workload([Subtask(title: "Write", estimatedHours: 3)], seconds: -1)
        XCTAssertTrue(result.isOverdue)
        XCTAssertEqual(result.remainingDays, 0)
        XCTAssertEqual(result.remainingHours, 3)
        XCTAssertNil(result.hoursPerDay)
    }

    func testExactDueDateIsOverdue() {
        let result = workload([Subtask(title: "Write", estimatedHours: 1)], seconds: 0)
        XCTAssertTrue(result.isOverdue)
        XCTAssertNil(result.hoursPerDay)
    }

    func testCompletedOverdueDeadlineStillNeedsZeroHours() {
        let result = workload([Subtask(title: "Done", estimatedHours: 3, isCompleted: true)], seconds: -1)
        XCTAssertTrue(result.isOverdue)
        XCTAssertEqual(result.progressPercentage, 100)
        XCTAssertEqual(result.hoursPerDay, 0)
    }

    func testEmptyOverdueDeadlineKeepsOverdueStatus() {
        let result = workload([], seconds: -1)
        XCTAssertTrue(result.isOverdue)
        XCTAssertEqual(result.progressPercentage, 0)
        XCTAssertEqual(result.hoursPerDay, 0)
    }

    func testCompletingReopeningAndDeletingRecalculatesWorkload() {
        var deadline = Deadline(title: "Project", dueDate: now.addingTimeInterval(172_800), subtasks: [
            Subtask(title: "First", estimatedHours: 4),
            Subtask(title: "Second", estimatedHours: 2)
        ])
        XCTAssertEqual(DeadlineWorkload(deadline: deadline, now: now).hoursPerDay, 3)
        deadline.subtasks[0].isCompleted = true
        let completed = DeadlineWorkload(deadline: deadline, now: now)
        XCTAssertEqual(completed.progressPercentage, 50)
        XCTAssertEqual(completed.hoursPerDay, 1)
        deadline.subtasks[0].isCompleted = false
        XCTAssertEqual(DeadlineWorkload(deadline: deadline, now: now).hoursPerDay, 3)
        deadline.subtasks.removeLast()
        let deleted = DeadlineWorkload(deadline: deadline, now: now)
        XCTAssertEqual(deleted.totalCount, 1)
        XCTAssertEqual(deleted.hoursPerDay, 2)
    }

    func testEditingDueDateAndPassingTimeRecalculateDailyHours() {
        var deadline = Deadline(title: "Project", dueDate: now.addingTimeInterval(345_600), subtasks: [
            Subtask(title: "Write", estimatedHours: 8)
        ])
        XCTAssertEqual(DeadlineWorkload(deadline: deadline, now: now).hoursPerDay, 2)
        deadline.dueDate = now.addingTimeInterval(172_800)
        XCTAssertEqual(DeadlineWorkload(deadline: deadline, now: now).hoursPerDay, 4)
        let later = now.addingTimeInterval(86_400)
        XCTAssertEqual(DeadlineWorkload(deadline: deadline, now: later).hoursPerDay, 8)
    }
}
