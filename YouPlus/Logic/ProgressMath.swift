import Foundation

/// Progress math per SPEC §3 (Consistency, Change, Outcome) and §4 "Progress".
/// Pure functions driven only by `[Habit]`, `[Answer]`, `today` and a calendar
/// — no SwiftData, no UI.
enum ProgressMath {

    /// What happened on a single due day for one habit.
    enum DayOutcome: String, Equatable, Sendable {
        case did
        case missed
        case unanswered
    }

    /// Outcome band for a habit's recent run — drives the Progress outcome line.
    enum OutcomeBand: String, Equatable, Sendable {
        /// ≥ 70% — "{benefit} · likely feeling it" (Did colour).
        case likelyFeelingIt
        /// 45–69% — "{benefit} · starting to show" (secondary text).
        case startingToShow
        /// < 45% — "{benefit} · needs a few more nights" (Warning colour).
        case needsMore
    }

    struct PerHabit: Equatable, Sendable {
        /// Up to 14 most-recent due days, oldest first. Shorter than 14 when
        /// the habit hasn't had 14 due days yet (new habit, sparse schedule).
        let outcomes: [DayOutcome]
        /// Did ÷ outcomes.count, rounded. Nil when `outcomes` is empty.
        let percent: Int?
    }

    /// One bar on the Progress chart. For Week/Month bars `date` is a day;
    /// for Year it's the first of that month. `dueCount == 0` means nothing
    /// was due in the bar's time range — the bar is drawn empty and reads
    /// as "no data" to VoiceOver.
    struct Bar: Equatable, Sendable {
        let date: Date
        /// 0…100 or nil when nothing was due.
        let percent: Int?
        let didCount: Int
        let dueCount: Int
    }

    // MARK: - period summary

    /// Big % for the currently selected period (SPEC §3 "Consistency %").
    static func periodConsistency(
        period: ProgressPeriod,
        habits: [Habit],
        answers: [Answer],
        today: Date,
        calendar: Calendar = .current
    ) -> Int? {
        consistency(
            days: periodDays(period, today: today, calendar: calendar),
            habits: habits,
            answers: answers,
            calendar: calendar
        )
    }

    /// Change in the big % vs the comparison baseline for this period
    /// (SPEC §3 "Change"):
    /// - Week: current 7 days vs the 7 days before.
    /// - Month: this calendar month-to-date vs last month (whole).
    /// - Year: this month (to date) vs January (whole) — explicitly *not*
    ///   year-to-date here, even though the big % is YTD.
    /// Nil when either side had no due days.
    static func periodChange(
        period: ProgressPeriod,
        habits: [Habit],
        answers: [Answer],
        today: Date,
        calendar: Calendar = .current
    ) -> Int? {
        let (currentDays, previousDays) = changeRanges(
            period, today: today, calendar: calendar
        )
        let current = consistency(
            days: currentDays, habits: habits, answers: answers, calendar: calendar
        )
        let previous = consistency(
            days: previousDays, habits: habits, answers: answers, calendar: calendar
        )
        guard let c = current, let p = previous else { return nil }
        return c - p
    }

    private static func changeRanges(
        _ period: ProgressPeriod, today: Date, calendar: Calendar
    ) -> (current: [Date], previous: [Date]) {
        switch period {
        case .week:
            let current = lastSevenDays(today: today, calendar: calendar)
            let todayStart = calendar.startOfDay(for: today)
            let previous: [Date]
            if let end = calendar.date(byAdding: .day, value: -7, to: todayStart) {
                previous = daysEnding(at: end, length: 7, calendar: calendar)
            } else {
                previous = []
            }
            return (current, previous)
        case .month:
            return (
                monthToDate(today: today, calendar: calendar),
                previousMonthDays(today: today, calendar: calendar)
            )
        case .year:
            return (
                monthToDate(today: today, calendar: calendar),
                monthDays(containing: januaryDate(in: today, calendar: calendar),
                          calendar: calendar)
            )
        }
    }

    /// Bars for the chart. Week → one per day of the last 7 days. Month → one
    /// per day from the 1st to today. Year → one per month from January
    /// through today's month.
    static func periodBars(
        period: ProgressPeriod,
        habits: [Habit],
        answers: [Answer],
        today: Date,
        calendar: Calendar = .current
    ) -> [Bar] {
        switch period {
        case .week:
            return dayBars(for: lastSevenDays(today: today, calendar: calendar),
                           habits: habits, answers: answers, calendar: calendar)
        case .month:
            return dayBars(for: monthToDate(today: today, calendar: calendar),
                           habits: habits, answers: answers, calendar: calendar)
        case .year:
            return monthBars(
                through: today, habits: habits, answers: answers, calendar: calendar
            )
        }
    }

    // MARK: - per habit (last 14 due days)

    /// Walks back from `today` through due days for `habit`, collecting up to
    /// 14 most-recent outcomes. Stops at `effectiveStartDate` so days before
    /// the habit existed are never counted. Returns outcomes oldest-first and
    /// the rounded Did share over what was collected.
    static func perHabit(
        habit: Habit,
        answers: [Answer],
        today: Date,
        calendar: Calendar = .current
    ) -> PerHabit {
        let answerMap = answersByDay(for: habit.id, answers: answers, calendar: calendar)
        let todayStart = calendar.startOfDay(for: today)
        let startDay = calendar.startOfDay(for: habit.effectiveStartDate)
        var outcomes: [DayOutcome] = []
        var cursor: Date? = todayStart
        while outcomes.count < 14, let day = cursor, day >= startDay {
            if ScheduleRules.isDue(habit, on: day, calendar: calendar) {
                outcomes.append(outcome(answer: answerMap[day]))
            }
            cursor = calendar.date(byAdding: .day, value: -1, to: day)
        }
        outcomes.reverse()
        let percent: Int?
        if outcomes.isEmpty {
            percent = nil
        } else {
            let did = outcomes.lazy.filter { $0 == .did }.count
            percent = roundedPercent(did: did, total: outcomes.count)
        }
        return PerHabit(outcomes: outcomes, percent: percent)
    }

    // MARK: - outcome band

    static func outcomeBand(percent: Int?) -> OutcomeBand? {
        guard let p = percent else { return nil }
        if p >= 70 { return .likelyFeelingIt }
        if p >= 45 { return .startingToShow }
        return .needsMore
    }

    // MARK: - period day ranges

    private static func periodDays(
        _ period: ProgressPeriod, today: Date, calendar: Calendar
    ) -> [Date] {
        switch period {
        case .week:  return lastSevenDays(today: today, calendar: calendar)
        case .month: return monthToDate(today: today, calendar: calendar)
        case .year:  return yearToDate(today: today, calendar: calendar)
        }
    }

    private static func lastSevenDays(today: Date, calendar: Calendar) -> [Date] {
        daysEnding(at: calendar.startOfDay(for: today), length: 7, calendar: calendar)
    }

    private static func monthToDate(today: Date, calendar: Calendar) -> [Date] {
        guard let firstOfMonth = calendar.date(
            from: calendar.dateComponents([.year, .month], from: today)
        ) else { return [] }
        let todayStart = calendar.startOfDay(for: today)
        return stride(fromDayInclusive: firstOfMonth, toDayInclusive: todayStart, calendar: calendar)
    }

    private static func previousMonthDays(today: Date, calendar: Calendar) -> [Date] {
        guard let firstOfThisMonth = calendar.date(
            from: calendar.dateComponents([.year, .month], from: today)
        ), let firstOfLastMonth = calendar.date(
            byAdding: .month, value: -1, to: firstOfThisMonth
        ), let lastOfLastMonth = calendar.date(
            byAdding: .day, value: -1, to: firstOfThisMonth
        ) else { return [] }
        return stride(
            fromDayInclusive: firstOfLastMonth,
            toDayInclusive: lastOfLastMonth,
            calendar: calendar
        )
    }

    private static func monthDays(containing date: Date, calendar: Calendar) -> [Date] {
        guard let firstOfMonth = calendar.date(
            from: calendar.dateComponents([.year, .month], from: date)
        ), let range = calendar.range(of: .day, in: .month, for: date) else {
            return []
        }
        return (0..<range.count).compactMap {
            calendar.date(byAdding: .day, value: $0, to: firstOfMonth)
        }
    }

    private static func yearToDate(today: Date, calendar: Calendar) -> [Date] {
        guard let firstOfYear = calendar.date(
            from: calendar.dateComponents([.year], from: today)
        ) else { return [] }
        return stride(
            fromDayInclusive: firstOfYear,
            toDayInclusive: calendar.startOfDay(for: today),
            calendar: calendar
        )
    }

    private static func januaryDate(in today: Date, calendar: Calendar) -> Date {
        var parts = calendar.dateComponents([.year], from: today)
        parts.month = 1
        parts.day = 1
        return calendar.date(from: parts) ?? today
    }

    private static func daysEnding(
        at endDay: Date, length: Int, calendar: Calendar
    ) -> [Date] {
        guard length > 0 else { return [] }
        var days: [Date] = []
        days.reserveCapacity(length)
        for offset in (0..<length).reversed() {
            if let d = calendar.date(byAdding: .day, value: -offset, to: endDay) {
                days.append(d)
            }
        }
        return days
    }

    private static func stride(
        fromDayInclusive start: Date,
        toDayInclusive end: Date,
        calendar: Calendar
    ) -> [Date] {
        let startDay = calendar.startOfDay(for: start)
        let endDay = calendar.startOfDay(for: end)
        guard startDay <= endDay else { return [] }
        var result: [Date] = []
        var cursor = startDay
        while cursor <= endDay {
            result.append(cursor)
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        return result
    }

    // MARK: - bars

    private static func dayBars(
        for days: [Date],
        habits: [Habit],
        answers: [Answer],
        calendar: Calendar
    ) -> [Bar] {
        days.map { day in
            dayBar(day: day, habits: habits, answers: answers, calendar: calendar)
        }
    }

    private static func dayBar(
        day: Date, habits: [Habit], answers: [Answer], calendar: Calendar
    ) -> Bar {
        var due = 0
        var did = 0
        for habit in habits where ScheduleRules.isDue(habit, on: day, calendar: calendar) {
            due += 1
            if answerValue(
                for: habit.id, on: day, answers: answers, calendar: calendar
            ) == .did {
                did += 1
            }
        }
        let percent: Int? = due > 0 ? roundedPercent(did: did, total: due) : nil
        return Bar(
            date: calendar.startOfDay(for: day),
            percent: percent,
            didCount: did,
            dueCount: due
        )
    }

    private static func monthBars(
        through today: Date,
        habits: [Habit],
        answers: [Answer],
        calendar: Calendar
    ) -> [Bar] {
        let currentMonth = calendar.component(.month, from: today)
        guard let yearStart = calendar.date(
            from: calendar.dateComponents([.year], from: today)
        ) else { return [] }

        return (1...currentMonth).compactMap { monthNumber -> Bar? in
            guard let firstOfMonth = calendar.date(
                byAdding: .month, value: monthNumber - 1, to: yearStart
            ) else { return nil }
            let days = monthDays(through: today, startingFrom: firstOfMonth, calendar: calendar)
            var due = 0
            var did = 0
            for day in days {
                for habit in habits where ScheduleRules.isDue(habit, on: day, calendar: calendar) {
                    due += 1
                    if answerValue(
                        for: habit.id, on: day, answers: answers, calendar: calendar
                    ) == .did {
                        did += 1
                    }
                }
            }
            let percent: Int? = due > 0 ? roundedPercent(did: did, total: due) : nil
            return Bar(
                date: firstOfMonth,
                percent: percent,
                didCount: did,
                dueCount: due
            )
        }
    }

    /// Days in `month` up to and including `today` — the current month ends
    /// at `today`; earlier months run to their last day.
    private static func monthDays(
        through today: Date,
        startingFrom firstOfMonth: Date,
        calendar: Calendar
    ) -> [Date] {
        guard let range = calendar.range(of: .day, in: .month, for: firstOfMonth),
              let lastOfMonth = calendar.date(
                byAdding: .day, value: range.count - 1, to: firstOfMonth
              )
        else { return [] }
        let todayStart = calendar.startOfDay(for: today)
        let end = min(lastOfMonth, todayStart)
        return stride(fromDayInclusive: firstOfMonth, toDayInclusive: end, calendar: calendar)
    }

    // MARK: - internals

    private static func consistency(
        days: [Date],
        habits: [Habit],
        answers: [Answer],
        calendar: Calendar
    ) -> Int? {
        var did = 0
        var denom = 0
        for day in days {
            for habit in habits where ScheduleRules.isDue(habit, on: day, calendar: calendar) {
                denom += 1
                if answerValue(
                    for: habit.id, on: day, answers: answers, calendar: calendar
                ) == .did {
                    did += 1
                }
            }
        }
        guard denom > 0 else { return nil }
        return roundedPercent(did: did, total: denom)
    }

    private static func answerValue(
        for habitId: UUID,
        on day: Date,
        answers: [Answer],
        calendar: Calendar
    ) -> AnswerValue? {
        let dayStart = calendar.startOfDay(for: day)
        return answers.first {
            $0.habitId == habitId && calendar.startOfDay(for: $0.day) == dayStart
        }?.value
    }

    private static func answersByDay(
        for habitId: UUID,
        answers: [Answer],
        calendar: Calendar
    ) -> [Date: AnswerValue] {
        var map: [Date: AnswerValue] = [:]
        for a in answers where a.habitId == habitId {
            map[calendar.startOfDay(for: a.day)] = a.value
        }
        return map
    }

    private static func outcome(answer: AnswerValue?) -> DayOutcome {
        switch answer {
        case .did: return .did
        case .missed: return .missed
        case .none: return .unanswered
        }
    }

    private static func roundedPercent(did: Int, total: Int) -> Int {
        guard total > 0 else { return 0 }
        let pct = Double(did) / Double(total) * 100
        return Int(pct.rounded(.toNearestOrAwayFromZero))
    }
}
