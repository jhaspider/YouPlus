import Foundation
import SwiftData

enum HabitActions {
    static func delete(_ habit: Habit, in context: ModelContext) throws {
        let id = habit.id
        let answers = try context.fetch(
            FetchDescriptor<Answer>(predicate: #Predicate { $0.habitId == id })
        )
        for answer in answers { context.delete(answer) }
        context.delete(habit)
        try context.save()
    }

    static func pause(_ habit: Habit, in context: ModelContext, at date: Date = .now) throws {
        habit.pausedAt = date
        try context.save()
    }

    static func resume(_ habit: Habit, in context: ModelContext) throws {
        habit.pausedAt = nil
        try context.save()
    }

    /// Counts stored answers for this habit — used by the Delete sheet's body copy.
    static func historyCount(for habit: Habit, in context: ModelContext) -> Int {
        let id = habit.id
        return (try? context.fetchCount(
            FetchDescriptor<Answer>(predicate: #Predicate { $0.habitId == id })
        )) ?? 0
    }
}
