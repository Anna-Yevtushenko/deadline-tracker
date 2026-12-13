import Foundation

struct DeadlineCountdown: Equatable {
    let days: Int
    let hours: Int
    let minutes: Int
    let seconds: Int
    let isOverdue: Bool

    init(dueDate: Date, now: Date = .now) {
        let interval = dueDate.timeIntervalSince(now)
        let totalSeconds = Int(abs(interval).rounded(.down))
        isOverdue = interval <= 0
        days = totalSeconds / 86_400
        hours = totalSeconds % 86_400 / 3_600
        minutes = totalSeconds % 3_600 / 60
        seconds = totalSeconds % 60
    }

    var text: String {
        let clock = String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        return days > 0 ? "\(days)d \(clock)" : clock
    }

    var caption: String {
        isOverdue ? "Overdue by" : "Time left"
    }
}

struct DeadlineCardViewModel {
    let id: UUID
    let title: String
    let notes: String
    let dueDate: Date
    let urgency: DeadlineUrgency
    let countdown: DeadlineCountdown

    init(deadline: Deadline, now: Date = .now) {
        id = deadline.id
        title = deadline.title
        notes = deadline.notes
        dueDate = deadline.dueDate
        urgency = DeadlineUrgency(dueDate: deadline.dueDate, now: now)
        countdown = DeadlineCountdown(dueDate: deadline.dueDate, now: now)
    }

    var dueDateText: String {
        dueDate.formatted(date: .abbreviated, time: .shortened)
    }

    var accessibilityLabel: String {
        "\(title), \(urgency.title), \(countdown.caption) \(countdown.text)"
    }
}
