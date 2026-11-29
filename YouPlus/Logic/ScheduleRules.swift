import Foundation

/// Answers "is this habit due on this date?" per SPEC §2.
enum ScheduleRules {
    static func isDue(_ habit: Habit, on date: Date, calendar: Calendar = .current) -> Bool {
        let targetDay = calendar.startOfDay(for: date)
        let createdDay = calendar.startOfDay(for: habit.createdAt)
        if targetDay < createdDay { return false }

        if let pausedAt = habit.pausedAt {
            let pausedDay = calendar.startOfDay(for: pausedAt)
            if targetDay >= pausedDay { return false }
        }

        return matches(
            schedule: habit.schedule,
            on: targetDay,
            createdDay: createdDay,
            calendar: calendar
        )
    }

    private static func matches(
        schedule: Schedule,
        on day: Date,
        createdDay: Date,
        calendar: Calendar
    ) -> Bool {
        switch schedule {
        case .daily:
            return true

        case .weekdays:
            let weekday = calendar.component(.weekday, from: day)
            return (2...6).contains(weekday) // Mon…Fri in Gregorian.

        case .weekly(let days):
            let weekday = calendar.component(.weekday, from: day)
            return days.contains { $0.rawValue == weekday }

        case .monthly(let targetDay):
            return matchesDayOfMonth(day, targetDay: targetDay, calendar: calendar)

        case .yearly(let month, let targetDay):
            let parts = calendar.dateComponents([.month], from: day)
            guard parts.month == month else { return false }
            return matchesDayOfMonth(day, targetDay: targetDay, calendar: calendar)

        case .everyNDays(let n):
            guard n > 0 else { return false }
            let diff = calendar.dateComponents([.day], from: createdDay, to: day).day ?? 0
            return diff % n == 0
        }
    }

    /// `day`'s day-of-month equals `targetDay`, or equals the month's last day
    /// when `targetDay` overshoots the month (e.g. 31st in a 30-day month).
    private static func matchesDayOfMonth(
        _ day: Date,
        targetDay: Int,
        calendar: Calendar
    ) -> Bool {
        guard let dayOfMonth = calendar.dateComponents([.day], from: day).day,
              let range = calendar.range(of: .day, in: .month, for: day)
        else { return false }
        let lastDayOfMonth = range.upperBound - 1
        let effective = min(targetDay, lastDayOfMonth)
        return dayOfMonth == effective
    }
}
