import Foundation

/// Pure helpers for deciding which days get a reminder and what the body
/// text looks like. Owns nothing about `UNUserNotificationCenter`.
enum ReminderPlanner {
    /// Start-of-day dates in `[from, from + days)` on which at least one of
    /// the given habits is due. Used to drive the next 7 scheduled morning +
    /// evening notifications (SPEC §3 "Notifications").
    static func daysWithAnyHabitDue(
        _ habits: [Habit],
        from start: Date,
        days: Int = 7,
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

    /// SPEC §3 "Notifications" · morning body (Roast mode off):
    /// "4 on today: Walk, Water, Read, Phone down at 10."
    /// Names should already be in display order (daily first, then sortOrder).
    static func morningBody(dueCount n: Int, habitNames: [String]) -> String {
        let joined = habitNames.joined(separator: ", ")
        return "\(n) on today: \(joined)."
    }

    /// SPEC §3 "Notifications" · evening body (Roast mode default, "spicy"):
    /// "Check-in's open. 5 questions. Be honest, we can tell."
    static func eveningBody(dueCount n: Int) -> String {
        let noun = n == 1 ? "question" : "questions"
        return "Check-in's open. \(n) \(noun). Be honest, we can tell."
    }
}
