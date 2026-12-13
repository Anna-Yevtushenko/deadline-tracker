import XCTest
import Combine
@testable import DeadlineTracker

@MainActor
final class DeadlineFilteringTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    override func setUp() {
        super.setUp()
        suiteName = "DeadlineFilteringTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultShowsAllDeadlinesSoonestFirst() {
        let viewModel = makeViewModel()
        XCTAssertEqual(viewModel.statusFilter, .all)
        XCTAssertEqual(viewModel.visibleDeadlines(at: now).map(\.title), ["Missed", "Tonight", "Weekend", "Next month"])
    }

    func testLatestFirstReversesDateOrder() {
        let viewModel = makeViewModel()
        viewModel.sortOrder = .latestFirst
        XCTAssertEqual(viewModel.visibleDeadlines(at: now).map(\.title), ["Next month", "Weekend", "Tonight", "Missed"])
    }

    func testStatusFilterShowsOnlyMatchingDeadlines() {
        let viewModel = makeViewModel()
        viewModel.statusFilter = .urgent
        XCTAssertEqual(viewModel.visibleDeadlines(at: now).map(\.title), ["Tonight"])
        viewModel.statusFilter = .upcoming
        XCTAssertEqual(viewModel.visibleDeadlines(at: now).map(\.title), ["Weekend", "Next month"])
        viewModel.statusFilter = .overdue
        XCTAssertEqual(viewModel.visibleDeadlines(at: now).map(\.title), ["Missed"])
    }

    func testFilterAndSortCombine() {
        let viewModel = makeViewModel()
        viewModel.statusFilter = .upcoming
        viewModel.sortOrder = .latestFirst
        XCTAssertEqual(viewModel.visibleDeadlines(at: now).map(\.title), ["Next month", "Weekend"])
    }

    func testCountsPerFilter() {
        let viewModel = makeViewModel()
        XCTAssertEqual(viewModel.count(for: .all, at: now), 4)
        XCTAssertEqual(viewModel.count(for: .urgent, at: now), 1)
        XCTAssertEqual(viewModel.count(for: .upcoming, at: now), 2)
        XCTAssertEqual(viewModel.count(for: .overdue, at: now), 1)
    }

    func testDeadlineMovesToOverdueAsTimePasses() {
        let viewModel = makeViewModel()
        viewModel.statusFilter = .overdue
        XCTAssertEqual(viewModel.visibleDeadlines(at: now.addingTimeInterval(7_201)).map(\.title), ["Missed", "Tonight"])
    }

    func testSwipeDeleteInFilteredListRemovesTheSwipedDeadline() {
        let clock = PassthroughSubject<Date, Never>()
        let viewModel = makeViewModel(ticker: clock.eraseToAnyPublisher())
        viewModel.startTicking()
        clock.send(now)
        viewModel.statusFilter = .upcoming
        viewModel.deleteVisibleDeadlines(at: IndexSet(integer: 1))
        XCTAssertEqual(viewModel.deadlines.map(\.title), ["Missed", "Tonight", "Weekend"])
    }

    func testDeleteWithOutOfRangeOffsetDoesNothing() {
        let clock = PassthroughSubject<Date, Never>()
        let viewModel = makeViewModel(ticker: clock.eraseToAnyPublisher())
        viewModel.startTicking()
        clock.send(now)
        viewModel.statusFilter = .urgent
        viewModel.deleteVisibleDeadlines(at: IndexSet(integer: 5))
        XCTAssertEqual(viewModel.deadlines.count, 4)
    }

    private func makeViewModel(ticker: AnyPublisher<Date, Never> = Empty().eraseToAnyPublisher()) -> DeadlineListViewModel {
        let store = DeadlineStore(defaults: defaults)
        store.save([
            Deadline(title: "Weekend", dueDate: now.addingTimeInterval(172_800)),
            Deadline(title: "Missed", dueDate: now.addingTimeInterval(-3_600)),
            Deadline(title: "Next month", dueDate: now.addingTimeInterval(2_592_000)),
            Deadline(title: "Tonight", dueDate: now.addingTimeInterval(7_200))
        ])
        defaults.set(true, forKey: "demo_deadlines_seeded_v1")
        defaults.set(true, forKey: "demo_deadlines_seeded_v2")
        return DeadlineListViewModel(store: store, ticker: ticker)
    }
}
