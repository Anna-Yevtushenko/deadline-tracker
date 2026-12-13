import Foundation
import Combine

@MainActor
final class DeadlineListViewModel: ObservableObject {
    @Published private(set) var deadlines: [Deadline]
    @Published var statusFilter: DeadlineStatusFilter = .all
    @Published var sortOrder: DeadlineSortOrder = .soonestFirst
    @Published private(set) var now: Date = .now
    private let store: DeadlineStore
    private let ticker: AnyPublisher<Date, Never>
    private var tickCancellable: AnyCancellable?

    init(store: DeadlineStore, ticker: AnyPublisher<Date, Never> = DeadlineListViewModel.secondTicker) {
        self.store = store
        self.ticker = ticker
        deadlines = store.load()
    }

    nonisolated deinit {}

    nonisolated static var secondTicker: AnyPublisher<Date, Never> {
        Timer.publish(every: 1, on: .main, in: .common).autoconnect().eraseToAnyPublisher()
    }

    var isTicking: Bool {
        tickCancellable != nil
    }

    func startTicking() {
        guard tickCancellable == nil else { return }
        now = .now
        tickCancellable = ticker.sink { [weak self] date in
            self?.now = date
        }
    }

    func stopTicking() {
        tickCancellable = nil
    }

    var urgentDeadlineCount: Int {
        deadlines.filter(isUrgent).count
    }

    func visibleDeadlines(at now: Date) -> [Deadline] {
        deadlines
            .filter { statusFilter.matches(DeadlineUrgency(dueDate: $0.dueDate, now: now)) }
            .sorted(by: sortOrder.areInIncreasingOrder)
    }

    func count(for filter: DeadlineStatusFilter, at now: Date) -> Int {
        deadlines.filter { filter.matches(DeadlineUrgency(dueDate: $0.dueDate, now: now)) }.count
    }

    func deleteVisibleDeadlines(at offsets: IndexSet) {
        let visible = visibleDeadlines(at: now)
        offsets.filter(visible.indices.contains).map { visible[$0] }.forEach(delete)
    }

    func create(title: String, notes: String, dueDate: Date) throws {
        try DeadlineValidator.validate(title: title, dueDate: dueDate)
        deadlines.append(Deadline(title: title, notes: notes, dueDate: dueDate))
        persist()
    }

    func update(_ deadline: Deadline, title: String, notes: String, dueDate: Date) throws {
        try DeadlineValidator.validate(title: title, dueDate: dueDate)
        guard let index = deadlines.firstIndex(where: { $0.id == deadline.id }) else { return }
        let current = deadlines[index]
        deadlines[index] = Deadline(id: current.id, title: title, notes: notes, dueDate: dueDate,
                                    createdAt: current.createdAt, subtasks: current.subtasks)
        persist()
    }

    func delete(_ deadline: Deadline) {
        deadlines.removeAll { $0.id == deadline.id }
        persist()
    }

    func mutateSubtasks(for deadlineID: UUID, _ mutation: (inout [Subtask]) throws -> Void) throws {
        guard let index = deadlines.firstIndex(where: { $0.id == deadlineID }) else {
            throw DeadlineDetailError.deadlineNotFound
        }
        var subtasks = deadlines[index].subtasks
        try mutation(&subtasks)
        deadlines[index].subtasks = subtasks
        persist()
    }

    private func isUrgent(_ deadline: Deadline) -> Bool {
        let interval = deadline.dueDate.timeIntervalSinceNow
        return interval > 0 && interval <= 86_400
    }

    private func persist() {
        deadlines.sort { $0.dueDate < $1.dueDate }
        store.save(deadlines)
    }
}
