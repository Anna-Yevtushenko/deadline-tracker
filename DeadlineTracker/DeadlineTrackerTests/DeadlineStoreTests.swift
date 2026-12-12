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
        store.save([deadline])
        XCTAssertEqual(store.load(), [deadline])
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
