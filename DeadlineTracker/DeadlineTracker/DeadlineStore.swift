import Foundation
final class DeadlineStore {
    private let storageKey = "saved_deadlines_v1"
    private let demoSeedKey = "demo_deadlines_seeded_v1"
    private let demoMigrationKey = "demo_deadlines_seeded_v2"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    nonisolated deinit {}

    func load() -> [Deadline] {
        guard let data = defaults.data(forKey: storageKey), let saved = try? JSONDecoder().decode([Deadline].self, from: data) else {
            let deadlines = demoDeadlines
            save(deadlines)
            defaults.set(true, forKey: demoSeedKey)
            defaults.set(true, forKey: demoMigrationKey)
            return deadlines
        }
        var deadlines = sorted(saved)
        if deadlines.isEmpty && !defaults.bool(forKey: demoSeedKey) {
            deadlines = demoDeadlines
            save(deadlines)
        }
        defaults.set(true, forKey: demoSeedKey)
        return addDemoDeadlinesIfNeeded(to: deadlines)
    }

    func save(_ deadlines: [Deadline]) {
        guard let data = try? JSONEncoder().encode(sorted(deadlines)) else { return }
        defaults.set(data, forKey: storageKey)
    }

    private func addDemoDeadlinesIfNeeded(to deadlines: [Deadline]) -> [Deadline] {
        guard !defaults.bool(forKey: demoMigrationKey) else { return deadlines }
        let existingTitles = Set(deadlines.map(\.title))
        let updatedDeadlines = sorted(deadlines + demoDeadlines.filter { !existingTitles.contains($0.title) })
        save(updatedDeadlines)
        defaults.set(true, forKey: demoMigrationKey)
        return updatedDeadlines
    }

    private var demoDeadlines: [Deadline] {
        let calendar = Calendar.current
        let now = Date.now
        return [
            Deadline(title: "Final Project", notes: "University", dueDate: calendar.date(byAdding: .day, value: 1, to: now)!),
            Deadline(title: "iOS App", notes: "SwiftUI Course", dueDate: calendar.date(byAdding: .day, value: 3, to: now)!),
            Deadline(title: "Team Presentation", notes: "Group assignment", dueDate: calendar.date(byAdding: .day, value: 7, to: now)!)
        ].sorted { $0.dueDate < $1.dueDate }
    }

    private func sorted(_ deadlines: [Deadline]) -> [Deadline] {
        deadlines.sorted { $0.dueDate < $1.dueDate }
    }
}
