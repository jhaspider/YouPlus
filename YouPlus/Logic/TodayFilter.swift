import Foundation

enum TodayFilter {
    /// Habits due on `date`, in display order. Daily first, then everyone else
    /// by `sortOrder` (SPEC §3: "daily habits first, then the rest").
    static func habitsDueToday(
        _ habits: [Habit],
        on date: Date = .now,
        calendar: Calendar = .current
    ) -> [Habit] {
        habits
            .filter { ScheduleRules.isDue($0, on: date, calendar: calendar) }
            .sorted { lhs, rhs in
                let lhsIsDaily = lhs.schedule == .daily
                let rhsIsDaily = rhs.schedule == .daily
                if lhsIsDaily != rhsIsDaily { return lhsIsDaily }
                return lhs.sortOrder < rhs.sortOrder
            }
    }

    private static let smallWords = [
        "Nothing", "One thing", "Two things", "Three things", "Four things",
        "Five things", "Six things", "Seven things", "Eight things", "Nine things", "Ten things"
    ]

    /// "One thing" / "Seven things" / "11 things" etc., used in the Today header line.
    static func countPhrase(_ n: Int) -> String {
        if n < 0 { return "Nothing" }
        if n < smallWords.count { return smallWords[n] }
        return "\(n) things"
    }
}
