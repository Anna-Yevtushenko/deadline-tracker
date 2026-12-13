import Foundation

/// "What's burning": picks the one deadline that needs attention now
/// and says what to do about it.
enum BurningDeadline {
    /// A deadline is still active if it has no subtasks yet
    /// or at least one subtask is not done.
    static func isActive(_ deadline: Deadline) -> Bool {
        deadline.subtasks.isEmpty || deadline.subtasks.contains { !$0.isCompleted }
    }

    /// The most critical deadline: the active one with the earliest due date.
    /// Overdue deadlines have the earliest dates, so they come first.
    /// Returns `nil` when nothing is active (empty state).
    static func mostCritical(in deadlines: [Deadline]) -> Deadline? {
        deadlines
            .filter(isActive)
            .min { $0.dueDate < $1.dueDate }
    }
}

/// The recommendation shown on the Focus screen for one deadline.
struct FocusAdvice: Equatable {
    let headline: String
    let message: String
    /// The subtask to start with: the first one that is not done.
    let nextSubtask: Subtask?

    init(deadline: Deadline, now: Date = .now) {
        let urgency = DeadlineUrgency(dueDate: deadline.dueDate, now: now)
        let workload = DeadlineWorkload(deadline: deadline, now: now)
        nextSubtask = deadline.subtasks.first { !$0.isCompleted }

        switch urgency {
        case .overdue: headline = "Overdue — act now"
        case .critical: headline = "Due within 24 hours"
        case .soon: headline = "Due in the next few days"
        case .onTrack: headline = "Nothing is on fire"
        }

        if urgency == .overdue {
            message = "The deadline has passed. Finish what is left or move the date."
        } else if let nextSubtask {
            let perDay = workload.hoursPerDay ?? 0
            message = "Start with \u{201C}\(nextSubtask.title)\u{201D} (\(Self.hoursText(nextSubtask.estimatedHours))). "
                + "Plan \(Self.hoursText(perDay)) per day to finish on time."
        } else {
            message = "Split this deadline into subtasks so you know where to start."
        }
    }

    /// 1 → "1 h", 1.5 → "1.5 h". Fixed locale so the text is the same on every device.
    static func hoursText(_ hours: Double) -> String {
        hours.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "en_US"))) + " h"
    }
}
