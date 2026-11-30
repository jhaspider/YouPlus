import Foundation

/// Which habits still need an answer tonight. Reuses `TodayFilter` for
/// the "due today, daily first, then sortOrder" order; then strips out
/// anything that already has an answer for today.
enum TonightPlan {
    static func cards(
        habits: [Habit],
        answers: [Answer],
        today: Date = .now,
        calendar: Calendar = .current
    ) -> [Habit] {
        let due = TodayFilter.habitsDueToday(habits, on: today, calendar: calendar)
        let todayStart = calendar.startOfDay(for: today)
        let answered: Set<UUID> = Set(
            answers
                .filter { calendar.startOfDay(for: $0.day) == todayStart }
                .map(\.habitId)
        )
        return due.filter { !answered.contains($0.id) }
    }
}
