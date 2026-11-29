import Foundation

/// Computes the next few dates on which a (schedule, createdAt) habit is due,
/// starting from `today` (inclusive). Used by the editor's "Next: …" line.
enum NextDates {
    static func upcoming(
        schedule: Schedule,
        createdAt: Date,
        from today: Date = .now,
        count: Int = 2,
        maxLookahead: Int = 400,
        calendar: Calendar = .current
    ) -> [Date] {
        let temp = Habit(
            name: "",
            icon: "",
            color: .teal,
            benefit: nil,
            question: "",
            schedule: schedule,
            time: nil,
            createdAt: createdAt,
            pausedAt: nil,
            sortOrder: 0
        )
        let startDay = calendar.startOfDay(for: today)
        var results: [Date] = []
        for offset in 0..<maxLookahead {
            guard let day = calendar.date(byAdding: .day, value: offset, to: startDay) else { continue }
            if ScheduleRules.isDue(temp, on: day, calendar: calendar) {
                results.append(day)
                if results.count == count { break }
            }
        }
        return results
    }
}
