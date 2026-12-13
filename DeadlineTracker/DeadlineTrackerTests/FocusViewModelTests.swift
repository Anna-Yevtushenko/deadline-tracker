import XCTest
import Combine
@testable import DeadlineTracker

@MainActor
final class FocusViewModelTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!
    private let now = Date.now
    private let day: TimeInterval = 86_400

    override func setUp() {
        super.setUp()
        suiteName = "FocusViewModelTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    /// A list view model with our own deadlines instead of the demo data.
    /// `Empty()` ticker: these tests do not need the clock.
    private func makeList(_ deadlines: [Deadline]) -> DeadlineListViewModel {
        let store = DeadlineStore(defaults: defaults)
        _ = store.load() // first load seeds demo data and marks it as done
        store.save(deadlines)
        return DeadlineListViewModel(store: store, ticker: Empty().eraseToAnyPublisher())
    }

    private func deadline(_ title: String, inDays days: Double, subtasks: [Subtask] = []) -> Deadline {
        Deadline(title: title, dueDate: now.addingTimeInterval(days * day), subtasks: subtasks)
    }

    func testShowsBurningDeadlineAndUpNext() {
        let list = makeList([deadline("Later", inDays: 5), deadline("Soon", inDays: 1), deadline("Middle", inDays: 3)])
        let focus = FocusViewModel(listViewModel: list)
        XCTAssertEqual(focus.burningDeadline?.title, "Soon")
        XCTAssertEqual(focus.upNext.map(\.title), ["Middle", "Later"])
        XCTAssertEqual(focus.advice(now: now)?.headline, "Due within 24 hours")
    }

    func testEmptyListHasNoBurningDeadlineOrAdvice() {
        let focus = FocusViewModel(listViewModel: makeList([]))
        XCTAssertNil(focus.burningDeadline)
        XCTAssertNil(focus.advice(now: now))
        XCTAssertTrue(focus.upNext.isEmpty)
    }

    func testFollowsChangesInTheSharedList() throws {
        let list = makeList([deadline("Old", inDays: 4)])
        let focus = FocusViewModel(listViewModel: list)
        XCTAssertEqual(focus.burningDeadline?.title, "Old")

        // A new, nearer deadline added on the Deadlines tab appears on Focus through Combine.
        try list.create(title: "New", notes: "", dueDate: now.addingTimeInterval(day))
        XCTAssertEqual(focus.burningDeadline?.title, "New")

        list.delete(try XCTUnwrap(focus.burningDeadline))
        XCTAssertEqual(focus.burningDeadline?.title, "Old")
    }

    func testCompleteNextSubtaskMovesAdviceAndIsSaved() throws {
        let list = makeList([deadline("Project", inDays: 2, subtasks: [
            Subtask(title: "Code", estimatedHours: 3),
            Subtask(title: "Test", estimatedHours: 1)
        ])])
        let focus = FocusViewModel(listViewModel: list)
        XCTAssertEqual(focus.advice(now: now)?.nextSubtask?.title, "Code")

        try focus.completeNextSubtask()
        XCTAssertEqual(focus.advice(now: now)?.nextSubtask?.title, "Test")

        // Saved: a fresh list view model reads it back from storage.
        let reloaded = DeadlineListViewModel(store: DeadlineStore(defaults: defaults), ticker: Empty().eraseToAnyPublisher())
        XCTAssertEqual(reloaded.deadlines.first?.subtasks.map(\.isCompleted), [true, false])
    }

    func testCompletingLastSubtaskMovesFocusToNextDeadline() throws {
        let list = makeList([
            deadline("Almost done", inDays: 1, subtasks: [Subtask(title: "Last", estimatedHours: 1)]),
            deadline("Next", inDays: 3)
        ])
        let focus = FocusViewModel(listViewModel: list)
        try focus.completeNextSubtask()
        XCTAssertEqual(focus.burningDeadline?.title, "Next")
    }

    func testCompleteNextSubtaskWithoutSubtasksChangesNothing() throws {
        let list = makeList([deadline("Essay", inDays: 1)])
        let focus = FocusViewModel(listViewModel: list)
        try focus.completeNextSubtask()
        XCTAssertEqual(list.deadlines.map(\.subtasks), [[]])
    }

    /// Memory: the Combine subscription uses [weak self], so the Focus view model
    /// is freed when the screen goes away, while the shared list keeps living.
    func testFocusViewModelIsDeallocatedWhileListRemainsAlive() throws {
        let list = makeList([deadline("Project", inDays: 2)])
        weak var weakFocus: FocusViewModel?
        autoreleasepool {
            let temporary = FocusViewModel(listViewModel: list)
            weakFocus = temporary
            XCTAssertEqual(temporary.burningDeadline?.title, "Project")
        }
        XCTAssertNil(weakFocus)

        // The list still works after the Focus view model is gone.
        try list.create(title: "Another", notes: "", dueDate: now.addingTimeInterval(day))
        XCTAssertEqual(list.deadlines.count, 2)
    }
}
