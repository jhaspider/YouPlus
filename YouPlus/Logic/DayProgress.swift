import Foundation

enum DayProgress {
    /// Day N shown on Today's trail. SPEC §3: "number of days on which you
    /// answered at least one card." We add 1 when today hasn't been answered
    /// yet so that first-ever launch reads "Day 1".
    static func dayNumber(
        answers: [Answer],
        today: Date = .now,
        calendar: Calendar = .current
    ) -> Int {
        let todayStart = calendar.startOfDay(for: today)
        let answeredDays = Set(answers.map { calendar.startOfDay(for: $0.day) })
            .filter { $0 <= todayStart }
        let todayAnswered = answeredDays.contains(todayStart)
        return answeredDays.count + (todayAnswered ? 0 : 1)
    }

    /// Distinct days answered within the current week (Mon-first), capped at 7.
    /// Drives the trail's waypoint progress.
    static func weekPosition(
        answers: [Answer],
        today: Date = .now,
        calendar: Calendar = .current
    ) -> Int {
        var cal = calendar
        cal.firstWeekday = 2 // Monday
        guard let interval = cal.dateInterval(of: .weekOfYear, for: today) else { return 0 }
        let distinct = Set(
            answers
                .map { cal.startOfDay(for: $0.day) }
                .filter { $0 >= interval.start && $0 < interval.end }
        )
        return min(7, distinct.count)
    }
}
