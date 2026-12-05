import Foundation

/// The noon edit rule. SPEC §3: "answers for a day can be changed until
/// 12:00 noon the next day. After that they lock." Unanswered habits can
/// also be answered inside the same window via Change an answer or the
/// late check-in flow on Today.
enum EditWindow {
    /// True while `now` is strictly before noon of `day + 1`. At noon the
    /// answers for `day` lock; one minute before noon they still edit. For
    /// previous-day cards pass the *check-in day* (the evening the answer
    /// was given), not `Answer.day` — use `isEditable(answer:)` for that.
    static func isEditable(
        day: Date,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> Bool {
        guard let deadline = noonOfNextDay(after: day, calendar: calendar) else {
            return false
        }
        return now < deadline
    }

    /// The edit window is anchored on when the check-in happened (SPEC §3:
    /// "answers given in a check-in can be changed until 12:00 noon the day
    /// after that check-in, including 'previous day' answers"). For sameDay
    /// answers that matches `answer.day`; for previousDay answers the
    /// `answeredAt` day is one later, so this returns the correct deadline.
    static func isEditable(
        answer: Answer,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> Bool {
        isEditable(
            day: calendar.startOfDay(for: answer.answeredAt),
            now: now,
            calendar: calendar
        )
    }

    /// Noon on the day *after* the start of `day`. Returned at 12:00:00
    /// local time via Calendar so DST shifts are handled.
    static func noonOfNextDay(after day: Date, calendar: Calendar) -> Date? {
        let dayStart = calendar.startOfDay(for: day)
        guard let nextDay = calendar.date(byAdding: .day, value: 1, to: dayStart) else {
            return nil
        }
        return calendar.date(
            bySettingHour: 12, minute: 0, second: 0, of: nextDay
        )
    }

    /// Late check-in window: the app is opened before 12:00 noon today, so
    /// yesterday's unanswered habits are still answerable (SPEC §3 "Late
    /// check-in").
    static func isBeforeNoonToday(
        now: Date = .now,
        calendar: Calendar = .current
    ) -> Bool {
        let noon = calendar.date(
            bySettingHour: 12, minute: 0, second: 0, of: calendar.startOfDay(for: now)
        )
        guard let noon else { return false }
        return now < noon
    }
}
