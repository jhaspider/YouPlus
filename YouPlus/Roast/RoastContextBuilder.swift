import Foundation

/// Bridges `[Habit] + [Answer]` to a `RoastLines.Context`. The caller supplies
/// tonight's score; the "worst habit" is the one with the lowest 14-day Did
/// rate (ties broken by the highest miss count, then earliest sortOrder) —
/// computed via `ProgressMath.perHabit` so the numbers always match Progress.
enum RoastContextBuilder {
    static func make(
        habits: [Habit],
        answers: [Answer],
        tonightDid: Int,
        tonightDue: Int,
        today: Date = .now,
        calendar: Calendar = .current
    ) -> RoastLines.Context {
        let worst = worstHabit(habits: habits, answers: answers, today: today, calendar: calendar)
        return RoastLines.Context(
            didCount: tonightDid,
            totalDue: tonightDue,
            worstHabitName: worst?.name,
            worstDid: worst?.did ?? 0,
            worstDue: worst?.due ?? 0
        )
    }

    private struct WorstHabit {
        let name: String
        let did: Int
        let due: Int
    }

    private static func worstHabit(
        habits: [Habit], answers: [Answer], today: Date, calendar: Calendar
    ) -> WorstHabit? {
        // Only consider habits that have had at least one due day with a miss
        // in the last 14; otherwise there's nothing to tease.
        let rows: [(habit: Habit, did: Int, due: Int, rate: Double)] = habits.compactMap { habit in
            let data = ProgressMath.perHabit(
                habit: habit, answers: answers, today: today, calendar: calendar
            )
            let total = data.outcomes.count
            guard total > 0 else { return nil }
            let didCount = data.outcomes.lazy.filter { $0 == .did }.count
            let missed = total - didCount
            guard missed > 0 else { return nil }
            let rate = Double(didCount) / Double(total)
            return (habit, didCount, total, rate)
        }
        guard let worst = rows.min(by: { lhs, rhs in
            if lhs.rate != rhs.rate { return lhs.rate < rhs.rate }
            // Tie-break: more misses first, then earliest sortOrder.
            let lhsMissed = lhs.due - lhs.did
            let rhsMissed = rhs.due - rhs.did
            if lhsMissed != rhsMissed { return lhsMissed > rhsMissed }
            return lhs.habit.sortOrder < rhs.habit.sortOrder
        }) else { return nil }
        return WorstHabit(name: worst.habit.name, did: worst.did, due: worst.due)
    }
}
