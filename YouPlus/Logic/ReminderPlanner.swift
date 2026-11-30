import Foundation

/// Pure helpers for deciding which days get a reminder and what the body
/// text looks like. Owns nothing about `UNUserNotificationCenter`.
enum ReminderPlanner {
    /// Start-of-day dates in `[from, from + days)` on which at least one of
    /// the given habits is due. Used to drive the next 14 scheduled notifications.
    static func daysWithAnyHabitDue(
        _ habits: [Habit],
        from start: Date,
        days: Int = 14,
        calendar: Calendar = .current
    ) -> [Date] {
        let startDay = calendar.startOfDay(for: start)
        var result: [Date] = []
        for offset in 0..<days {
            guard let day = calendar.date(byAdding: .day, value: offset, to: startDay) else { continue }
            let anyDue = habits.contains { ScheduleRules.isDue($0, on: day, calendar: calendar) }
            if anyDue { result.append(day) }
        }
        return result
    }

    /// How many of the given habits are due on `day`.
    static func dueCount(
        on day: Date,
        habits: [Habit],
        calendar: Calendar = .current
    ) -> Int {
        habits.filter { ScheduleRules.isDue($0, on: day, calendar: calendar) }.count
    }

    /// Body text per SPEC §3 Reminder, with "card" vs "cards" shaped by count.
    static func notificationBody(dueCount n: Int) -> String {
        if n == 1 { return "1 quick card for today." }
        return "\(n) quick cards for today."
    }
}
