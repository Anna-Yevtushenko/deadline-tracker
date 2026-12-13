import XCTest
@testable import DeadlineTracker

final class DeadlineStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "DeadlineStoreTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testFirstLaunchSeedsThreeDemoDeadlines() {
        XCTAssertEqual(DeadlineStore(defaults: defaults).load().map(\.title), ["Final Project", "iOS App", "Team Presentation"])
    }

    func testSaveAndLoadPreservesDeadline() {
        let store = DeadlineStore(defaults: defaults)
        let deadline = Deadline(title: "Persistent", notes: "Saved locally", dueDate: .now.addingTimeInterval(3_600))
        _ = store.load()
        store.save([deadline])
        XCTAssertEqual(store.load(), [deadline])
    }

    func testNewDeadlineStartsWithNoSubtasks() {
        let deadline = Deadline(title: "New", dueDate: .now)
        XCTAssertTrue(deadline.subtasks.isEmpty)
    }

    func testLegacyDeadlineWithoutSubtasksIsLoaded() throws {
        let deadline = Deadline(title: "Legacy", notes: "Existing notes", dueDate: .now)
        let encoded = try JSONEncoder().encode(deadline)
        var legacy = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        legacy.removeValue(forKey: "subtasks")
        defaults.set(try JSONSerialization.data(withJSONObject: [legacy]), forKey: "saved_deadlines_v1")
        defaults.set(true, forKey: "demo_deadlines_seeded_v1")
        defaults.set(true, forKey: "demo_deadlines_seeded_v2")

        let loaded = DeadlineStore(defaults: defaults).load()
        XCTAssertEqual(loaded, [deadline])
        XCTAssertTrue(loaded.first?.subtasks.isEmpty == true)
    }

    func testSaveAndReloadPreservesSubtaskFields() {
        let store = DeadlineStore(defaults: defaults)
        _ = store.load()
        let subtasks = [
            Subtask(title: "  Research  ", estimatedHours: 1.5, isCompleted: true),
            Subtask(title: "Write report", estimatedHours: 3)
        ]
        let deadline = Deadline(title: "Project", dueDate: .now.addingTimeInterval(3_600), subtasks: subtasks)
        store.save([deadline])

        let loaded = DeadlineStore(defaults: defaults).load()
        XCTAssertEqual(loaded, [deadline])
        XCTAssertEqual(loaded.first?.subtasks.first?.title, "Research")
        XCTAssertEqual(loaded.first?.subtasks.last?.isCompleted, false)
    }

    func testMigrationAddsDemosAlongsideExistingDeadlineOnlyOnce() throws {
        let existing = Deadline(title: "My deadline", dueDate: .now.addingTimeInterval(3_600))
        defaults.set(try JSONEncoder().encode([existing]), forKey: "saved_deadlines_v1")
        defaults.set(true, forKey: "demo_deadlines_seeded_v1")
        let store = DeadlineStore(defaults: defaults)
        XCTAssertEqual(store.load().count, 4)
        XCTAssertEqual(store.load().count, 4)
    }
}
