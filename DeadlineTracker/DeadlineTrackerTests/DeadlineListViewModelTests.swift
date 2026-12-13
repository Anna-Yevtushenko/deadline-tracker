import XCTest
@testable import DeadlineTracker

@MainActor
final class DeadlineListViewModelTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "DeadlineListViewModelTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testCreateSortsDeadlinesByDueDate() throws {
        let viewModel = makeViewModel()
        let now = Date.now
        try viewModel.create(title: "Later", notes: "", dueDate: now.addingTimeInterval(172_800))
        try viewModel.create(title: "Sooner", notes: "", dueDate: now.addingTimeInterval(60))
        let titles = viewModel.deadlines.map(\.title)
        XCTAssertLessThan(titles.firstIndex(of: "Sooner")!, titles.firstIndex(of: "Later")!)
    }

    func testUpdateKeepsIdentityAndChangesValues() throws {
        let viewModel = makeViewModel()
        let original = viewModel.deadlines[0]
        let date = Date.now.addingTimeInterval(600)
        try viewModel.update(original, title: "Updated", notes: "New note", dueDate: date)
        let updated = try XCTUnwrap(viewModel.deadlines.first { $0.id == original.id })
        XCTAssertEqual(updated.title, "Updated")
        XCTAssertEqual(updated.notes, "New note")
        XCTAssertEqual(updated.dueDate.timeIntervalSince1970, date.timeIntervalSince1970, accuracy: 0.01)
    }

    func testUpdatePreservesSubtasksFromCurrentDeadline() throws {
        let store = DeadlineStore(defaults: defaults)
        _ = store.load()
        let subtask = Subtask(title: "Research", estimatedHours: 2, isCompleted: true)
        let original = Deadline(title: "Original", dueDate: .now.addingTimeInterval(3_600), subtasks: [subtask])
        store.save([original])
        let viewModel = DeadlineListViewModel(store: store)
        var stale = original
        stale.subtasks = []
        try viewModel.update(stale, title: "Updated", notes: "New note", dueDate: .now.addingTimeInterval(7_200))

        XCTAssertEqual(viewModel.deadlines.first?.subtasks, [subtask])
        XCTAssertEqual(store.load().first?.subtasks, [subtask])
        XCTAssertEqual(viewModel.deadlines.first?.id, original.id)
    }

    func testDeleteRemovesOnlyRequestedDeadline() {
        let viewModel = makeViewModel()
        let deadline = viewModel.deadlines[1]
        viewModel.delete(deadline)
        XCTAssertEqual(viewModel.deadlines.count, 2)
        XCTAssertFalse(viewModel.deadlines.contains { $0.id == deadline.id })
    }

    func testUrgentCountIncludesOnlyNextTwentyFourHours() throws {
        let viewModel = makeViewModel()
        let initialUrgentCount = viewModel.urgentDeadlineCount
        try viewModel.create(title: "Urgent", notes: "", dueDate: .now.addingTimeInterval(3_600))
        try viewModel.create(title: "Later", notes: "", dueDate: .now.addingTimeInterval(90_000))
        XCTAssertEqual(viewModel.urgentDeadlineCount, initialUrgentCount + 1)
    }

    func testChangesPersistAfterViewModelIsRecreated() throws {
        let store = DeadlineStore(defaults: defaults)
        let viewModel = DeadlineListViewModel(store: store)
        try viewModel.create(title: "Persistent", notes: "Saved locally", dueDate: .now.addingTimeInterval(3_600))
        XCTAssertTrue(DeadlineListViewModel(store: store).deadlines.contains { $0.title == "Persistent" && $0.notes == "Saved locally" })
    }

    private func makeViewModel() -> DeadlineListViewModel {
        DeadlineListViewModel(store: DeadlineStore(defaults: defaults))
    }
}
