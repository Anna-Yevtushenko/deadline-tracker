import Foundation

enum DeadlineUrgency: Int, CaseIterable, Comparable {
    case overdue
    case critical
    case soon
    case onTrack

    static let criticalWindow: TimeInterval = 86_400
    static let soonWindow: TimeInterval = 259_200

    init(dueDate: Date, now: Date = .now) {
        let remaining = dueDate.timeIntervalSince(now)
        switch remaining {
        case ...0: self = .overdue
        case ...Self.criticalWindow: self = .critical
        case ...Self.soonWindow: self = .soon
        default: self = .onTrack
        }
    }

    var title: String {
        switch self {
        case .overdue: "Overdue"
        case .critical: "Urgent"
        case .soon: "Due soon"
        case .onTrack: "On track"
        }
    }

    static func < (lhs: DeadlineUrgency, rhs: DeadlineUrgency) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

enum DeadlineStatusFilter: String, CaseIterable, Identifiable {
    case all
    case urgent
    case upcoming
    case overdue

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "All"
        case .urgent: "Urgent"
        case .upcoming: "Upcoming"
        case .overdue: "Overdue"
        }
    }

    func matches(_ urgency: DeadlineUrgency) -> Bool {
        switch self {
        case .all: true
        case .urgent: urgency == .critical
        case .upcoming: urgency == .soon || urgency == .onTrack
        case .overdue: urgency == .overdue
        }
    }
}

enum DeadlineSortOrder: String, CaseIterable, Identifiable {
    case soonestFirst
    case latestFirst

    var id: Self { self }

    var title: String {
        switch self {
        case .soonestFirst: "Soonest first"
        case .latestFirst: "Latest first"
        }
    }

    func areInIncreasingOrder(_ lhs: Deadline, _ rhs: Deadline) -> Bool {
        switch self {
        case .soonestFirst: lhs.dueDate < rhs.dueDate
        case .latestFirst: lhs.dueDate > rhs.dueDate
        }
    }
}
