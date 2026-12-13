import Foundation

struct DeadlineWorkload {
    let totalCount: Int
    let completedCount: Int
    let remainingHours: Double
    let remainingDays: Int
    let isOverdue: Bool

    var progress: Double {
        guard totalCount > 0 else { return 0 }
        return Double(completedCount) / Double(totalCount)
    }

    var progressPercentage: Double { progress * 100 }

    var hoursPerDay: Double? {
        guard remainingHours > 0 else { return 0 }
        guard remainingDays > 0 else { return nil }
        return remainingHours / Double(remainingDays)
    }

    init(deadline: Deadline, now: Date = .now) {
        let unfinished = deadline.subtasks.filter { !$0.isCompleted }
        totalCount = deadline.subtasks.count
        completedCount = totalCount - unfinished.count
        remainingHours = unfinished.reduce(0) { $0 + $1.estimatedHours }

        let interval = deadline.dueDate.timeIntervalSince(now)
        isOverdue = interval <= 0
        remainingDays = isOverdue ? 0 : max(1, Int((interval / 86_400).rounded(.up)))
    }
}
