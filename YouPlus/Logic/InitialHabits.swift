import Foundation
import SwiftData

/// One-time seeder for the four habits added via chat request.
/// Remove this file once the Add-a-habit screen ships.
enum InitialHabits {
    private static let seededKey = "YouPlus.hasSeededInitialHabits.v1"

    @MainActor
    static func seedIfNeeded(into context: ModelContext) {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: seededKey) else { return }

        let now = Date()
        let seeds: [Habit] = [
            Habit(
                name: "Walk for 30 mins",
                icon: "figure.walk",
                color: .teal,
                benefit: "Lifts your mood and energy",
                question: "Did you walk today?",
                schedule: .daily,
                time: nil,
                createdAt: now,
                pausedAt: nil,
                sortOrder: 0
            ),
            Habit(
                name: "Don't smoke",
                icon: "nosign",
                color: .rose,
                benefit: "Clearer lungs, more years",
                question: "Stayed smoke-free?",
                schedule: .daily,
                time: nil,
                createdAt: now,
                pausedAt: nil,
                sortOrder: 1
            ),
            Habit(
                name: "Screen time under 3 hours",
                icon: "iphone.slash",
                color: .indigo,
                benefit: "Hours back in your day",
                question: "Under 3 hours today?",
                schedule: .daily,
                time: nil,
                createdAt: now,
                pausedAt: nil,
                sortOrder: 2
            ),
            Habit(
                name: "Vocabulary",
                icon: "character.book.closed",
                color: .amber,
                benefit: "A richer way with words",
                question: "Did you work on it today?",
                schedule: .daily,
                time: nil,
                createdAt: now,
                pausedAt: nil,
                sortOrder: 3
            )
        ]

        for habit in seeds { context.insert(habit) }
        try? context.save()
        defaults.set(true, forKey: seededKey)
    }
}
