import XCTest
import Combine
@testable import DeadlineTracker

@MainActor
final class DeadlineTickerTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!
    private var clock: PassthroughSubject<Date, Never>!

    override func setUp() {
        super.setUp()
        suiteName = "DeadlineTickerTests.\(UUID().uuidString)"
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

    func testTickUpdatesCurrentTime() {
        let viewModel = makeViewModel()
        let tick = Date(timeIntervalSince1970: 1_800_000_000)
        viewModel.startTicking()
        clock.send(tick)
        XCTAssertEqual(viewModel.now, tick)
    }

    func testStopTickingIgnoresFurtherTicks() {
        let viewModel = makeViewModel()
        let first = Date(timeIntervalSince1970: 1_800_000_000)
        viewModel.startTicking()
        clock.send(first)
        viewModel.stopTicking()
        clock.send(first.addingTimeInterval(1))
        XCTAssertEqual(viewModel.now, first)
        XCTAssertFalse(viewModel.isTicking)
    }

    func testStartTickingTwiceKeepsSingleSubscription() {
        let viewModel = makeViewModel()
        var publishCount = 0
        let cancellable = viewModel.$now.dropFirst().sink { _ in publishCount += 1 }
        viewModel.startTicking()
        viewModel.startTicking()
        clock.send(.now)
        XCTAssertEqual(publishCount, 2)
        cancellable.cancel()
    }

    func testTickingViewModelIsDeallocatedWithoutRetainCycle() {
        weak var weakViewModel: DeadlineListViewModel?
        autoreleasepool {
            let viewModel = makeViewModel()
            viewModel.startTicking()
            clock.send(.now)
            weakViewModel = viewModel
        }
        XCTAssertNil(weakViewModel)
    }

    func testRealTimerTicksAboutEverySecond() {
        let viewModel = DeadlineListViewModel(store: DeadlineStore(defaults: defaults))
        let ticked = expectation(description: "timer ticked")
        let start = Date.now
        let cancellable = viewModel.$now.dropFirst(2).first().sink { _ in ticked.fulfill() }
        viewModel.startTicking()
        wait(for: [ticked], timeout: 3)
        XCTAssertGreaterThanOrEqual(viewModel.now.timeIntervalSince(start), 0.9)
        viewModel.stopTicking()
        cancellable.cancel()
    }

    private func makeViewModel() -> DeadlineListViewModel {
        DeadlineListViewModel(store: DeadlineStore(defaults: defaults), ticker: clock.eraseToAnyPublisher())
    }
}
