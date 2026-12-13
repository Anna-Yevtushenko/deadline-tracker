import XCTest
import Combine
@testable import DeadlineTracker

@MainActor
final class DeadlineDetailViewModelTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!
    private var clock: PassthroughSubject<Date, Never>!
    private let now = Date.now

    override func setUp() {
        super.setUp()
        suiteName = "DeadlineDetailViewModelTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        clock = PassthroughSubject()
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        clock = nil
        super.tearDown()
    }

    private func makeModels(subtasks: [Subtask] = []) -> (DeadlineListViewModel, DeadlineDetailViewModel) {
        let store = DeadlineStore(defaults: defaults)
        _ = store.load()
        let deadline = Deadline(title: "Project", dueDate: now.addingTimeInterval(345_600), subtasks: subtasks)
        let other = Deadline(title: "Other", dueDate: now.addingTimeInterval(432_000))
        store.save([deadline, other])
        let list = DeadlineListViewModel(store: store, ticker: clock.eraseToAnyPublisher())
        list.startTicking()
        clock.send(now)
        return (list, DeadlineDetailViewModel(deadlineID: deadline.id, listViewModel: list))
    }

    func testAddingSubtaskTrimsTitleAndPersistsOnlySelectedDeadline() throws {
        let (list, detail) = makeModels()
        try detail.addSubtask(title: "  Research  ", estimatedHours: 2.5)
        let task = try XCTUnwrap(detail.subtasks.first)
        XCTAssertEqual(task.title, "Research")
        XCTAssertEqual(task.estimatedHours, 2.5)
        XCTAssertFalse(task.isCompleted)
        XCTAssertEqual(list.deadlines.first?.subtasks, [task])
        XCTAssertTrue(list.deadlines.last?.subtasks.isEmpty == true)
        XCTAssertEqual(DeadlineStore(defaults: defaults).load().first?.subtasks, [task])
    }

    func testToggleUpdatesProgressAndWorkloadAndCanBeReversed() throws {
        let task = Subtask(title: "Research", estimatedHours: 4)
        let (_, detail) = makeModels(subtasks: [task, Subtask(title: "Write", estimatedHours: 8)])
        XCTAssertEqual(detail.workload?.hoursPerDay, 3)
        try detail.toggleSubtask(id: task.id)
        XCTAssertEqual(detail.workload?.progressPercentage, 50)
        XCTAssertEqual(detail.workload?.remainingHours, 8)
        XCTAssertEqual(detail.workload?.hoursPerDay, 2)
        try detail.toggleSubtask(id: task.id)
        XCTAssertEqual(detail.workload?.progressPercentage, 0)
        XCTAssertEqual(detail.workload?.hoursPerDay, 3)
    }

    func testEditingPreservesIdentityAndCompletion() throws {
        let task = Subtask(title: "Research", estimatedHours: 2, isCompleted: true)
        let (_, detail) = makeModels(subtasks: [task])
        try detail.updateSubtask(id: task.id, title: "  Review  ", estimatedHours: 3.5)
        let edited = try XCTUnwrap(detail.subtasks.first)
        XCTAssertEqual(edited.id, task.id)
        XCTAssertEqual(edited.title, "Review")
        XCTAssertEqual(edited.estimatedHours, 3.5)
        XCTAssertTrue(edited.isCompleted)
        XCTAssertEqual(DeadlineStore(defaults: defaults).load().first?.subtasks, [edited])
    }

    func testDeletionRecalculatesProgressAndPersists() throws {
        let task = Subtask(title: "Research", estimatedHours: 2)
        let done = Subtask(title: "Plan", estimatedHours: 1, isCompleted: true)
        let (_, detail) = makeModels(subtasks: [task, done])
        try detail.deleteSubtask(id: task.id)
        XCTAssertEqual(detail.subtasks, [done])
        XCTAssertEqual(detail.workload?.progressPercentage, 100)
        XCTAssertEqual(detail.workload?.hoursPerDay, 0)
        XCTAssertEqual(DeadlineStore(defaults: defaults).load().first?.subtasks, [done])
    }

    func testRejectsBlankAndLongTitlesWithoutMutatingState() {
        let (_, detail) = makeModels()
        XCTAssertThrowsError(try detail.addSubtask(title: " \n ", estimatedHours: 1)) {
            XCTAssertEqual($0 as? SubtaskValidationError, .emptyTitle)
        }
        XCTAssertThrowsError(try detail.addSubtask(title: String(repeating: "a", count: 81), estimatedHours: 1)) {
            XCTAssertEqual($0 as? SubtaskValidationError, .titleTooLong)
        }
        XCTAssertTrue(detail.subtasks.isEmpty)
    }

    func testRejectsInvalidHoursWithoutMutatingState() {
        let (_, detail) = makeModels()
        for hours in [0.0, -1, .nan, .infinity, -.infinity, 1_000.1] {
            XCTAssertThrowsError(try detail.addSubtask(title: "Task", estimatedHours: hours)) {
                XCTAssertEqual($0 as? SubtaskValidationError, .invalidHours)
            }
        }
        XCTAssertTrue(detail.subtasks.isEmpty)
        XCTAssertTrue(DeadlineStore(defaults: defaults).load().first?.subtasks.isEmpty == true)
    }

    func testAcceptsBoundaryValues() throws {
        let (_, detail) = makeModels()
        try detail.addSubtask(title: String(repeating: "a", count: 80), estimatedHours: 1_000)
        try detail.addSubtask(title: "Short", estimatedHours: 0.25)
        XCTAssertEqual(detail.subtasks.count, 2)
        XCTAssertEqual(detail.workload?.remainingHours, 1_000.25)
    }

    func testInvalidEditPreservesOriginalTask() {
        let task = Subtask(title: "Research", estimatedHours: 2)
        let (_, detail) = makeModels(subtasks: [task])
        XCTAssertThrowsError(try detail.updateSubtask(id: task.id, title: "New", estimatedHours: 0)) {
            XCTAssertEqual($0 as? SubtaskValidationError, .invalidHours)
        }
        XCTAssertEqual(detail.subtasks, [task])
    }

    func testUnknownSubtaskThrowsWithoutChangingExistingTasks() {
        let task = Subtask(title: "Research", estimatedHours: 2)
        let (_, detail) = makeModels(subtasks: [task])
        let unknown = UUID()
        XCTAssertThrowsError(try detail.toggleSubtask(id: unknown)) {
            XCTAssertEqual($0 as? DeadlineDetailError, .subtaskNotFound)
        }
        XCTAssertThrowsError(try detail.updateSubtask(id: unknown, title: "New", estimatedHours: 1)) {
            XCTAssertEqual($0 as? DeadlineDetailError, .subtaskNotFound)
        }
        XCTAssertThrowsError(try detail.deleteSubtask(id: unknown)) {
            XCTAssertEqual($0 as? DeadlineDetailError, .subtaskNotFound)
        }
        XCTAssertEqual(detail.subtasks, [task])
    }

    func testDeadlineDeletionClearsDetailAndPreventsChanges() throws {
        let (list, detail) = makeModels()
        list.delete(try XCTUnwrap(detail.deadline))
        XCTAssertNil(detail.deadline)
        XCTAssertNil(detail.workload)
        XCTAssertThrowsError(try detail.addSubtask(title: "Task", estimatedHours: 1)) {
            XCTAssertEqual($0 as? DeadlineDetailError, .deadlineNotFound)
        }
        XCTAssertEqual(list.deadlines.count, 1)
    }

    func testDeadlineEditUpdatesDetailAndPreservesSubtasks() throws {
        let task = Subtask(title: "Research", estimatedHours: 8)
        let (list, detail) = makeModels(subtasks: [task])
        try list.update(XCTUnwrap(detail.deadline), title: "Updated", notes: "Notes", dueDate: now.addingTimeInterval(172_800))
        XCTAssertEqual(detail.deadline?.title, "Updated")
        XCTAssertEqual(detail.subtasks, [task])
        XCTAssertEqual(detail.workload?.hoursPerDay, 4)
    }

    func testMultipleDetailModelsObserveSameDeadline() throws {
        let (list, detail) = makeModels()
        let second = DeadlineDetailViewModel(deadlineID: detail.deadlineID, listViewModel: list)
        try detail.addSubtask(title: "Research", estimatedHours: 4)
        let task = try XCTUnwrap(second.subtasks.first)
        try second.toggleSubtask(id: task.id)
        XCTAssertEqual(detail.workload?.progressPercentage, 100)
        XCTAssertEqual(second.workload?.hoursPerDay, 0)
    }

    func testClockChangesWorkloadUntilDeadlineBecomesOverdue() {
        let (_, detail) = makeModels(subtasks: [Subtask(title: "Research", estimatedHours: 8)])
        XCTAssertEqual(detail.workload?.hoursPerDay, 2)
        clock.send(now.addingTimeInterval(172_800))
        XCTAssertEqual(detail.workload?.hoursPerDay, 4)
        clock.send(now.addingTimeInterval(345_600))
        XCTAssertTrue(detail.workload?.isOverdue == true)
        XCTAssertNil(detail.workload?.hoursPerDay)
    }

    func testDetailViewModelIsDeallocatedWhileListRemainsAlive() {
        let (list, detail) = makeModels()
        weak var weakDetail: DeadlineDetailViewModel?
        autoreleasepool {
            let temporary = DeadlineDetailViewModel(deadlineID: detail.deadlineID, listViewModel: list)
            weakDetail = temporary
        }
        XCTAssertNil(weakDetail)
        clock.send(now.addingTimeInterval(1))
        XCTAssertEqual(detail.now, now.addingTimeInterval(1))
    }
}
