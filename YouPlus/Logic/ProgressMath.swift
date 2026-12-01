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

    // MARK: - windows

    /// Consistency over a window of `days` days ending on `today` inclusive.
    /// Returns nil when no habit was due at any point in the window.
    static func windowConsistency(
        habits: [Habit],
        answers: [Answer],
        today: Date,
        days: Int,
        calendar: Calendar = .current
    ) -> Int? {
        let range = windowRange(today: today, days: days, backBy: 0, calendar: calendar)
        return consistency(habits: habits, answers: answers, days: range, calendar: calendar)
    }

    /// Current window's % minus the previous window's % (the same `days`-sized
    /// window immediately before the current one). Nil when either side had
    /// no due days — we can't compare against a void.
    static func windowChange(
        habits: [Habit],
        answers: [Answer],
        today: Date,
        days: Int,
        calendar: Calendar = .current
    ) -> Int? {
        let current = windowConsistency(
            habits: habits, answers: answers, today: today, days: days, calendar: calendar
        )
        let previousRange = windowRange(today: today, days: days, backBy: days, calendar: calendar)
        let previous = consistency(
            habits: habits, answers: answers, days: previousRange, calendar: calendar
        )
        guard let c = current, let p = previous else { return nil }
        return c - p
    }

    /// Daily consistency for each day in the window, oldest first. Each entry
    /// is Did ÷ (due habits that day), rounded. Nil for days with nothing due.
    static func dailySeries(
        habits: [Habit],
        answers: [Answer],
        today: Date,
        days: Int,
        calendar: Calendar = .current
    ) -> [Int?] {
        windowRange(today: today, days: days, backBy: 0, calendar: calendar).map { day in
            dayPercent(habits: habits, answers: answers, day: day, calendar: calendar)
        }
    }

    // MARK: - per habit (last 14 due days)

    /// Walks back from `today` through due days for `habit`, collecting up to
    /// 14 most-recent outcomes. Stops at `createdAt` so days before the habit
    /// existed are never counted. Returns outcomes oldest-first and the
    /// rounded Did share over what was collected.
    static func perHabit(
        habit: Habit,
        answers: [Answer],
        today: Date,
        calendar: Calendar = .current
    ) -> PerHabit {
        let answerMap = answersByDay(for: habit.id, answers: answers, calendar: calendar)
        let todayStart = calendar.startOfDay(for: today)
        let createdDay = calendar.startOfDay(for: habit.createdAt)
        var outcomes: [DayOutcome] = []
        var cursor: Date? = todayStart
        while outcomes.count < 14, let day = cursor, day >= createdDay {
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

    // MARK: - internals

    private static func windowRange(
        today: Date,
        days: Int,
        backBy: Int,
        calendar: Calendar
    ) -> [Date] {
        guard days > 0 else { return [] }
        let todayStart = calendar.startOfDay(for: today)
        guard let end = calendar.date(byAdding: .day, value: -backBy, to: todayStart) else {
            return []
        }
        var result: [Date] = []
        result.reserveCapacity(days)
        for offset in (0..<days).reversed() {
            if let d = calendar.date(byAdding: .day, value: -offset, to: end) {
                result.append(d)
            }
        }
        return result
    }

    private static func consistency(
        habits: [Habit],
        answers: [Answer],
        days: [Date],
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

    private static func dayPercent(
        habits: [Habit],
        answers: [Answer],
        day: Date,
        calendar: Calendar
    ) -> Int? {
        var did = 0
        var denom = 0
        for habit in habits where ScheduleRules.isDue(habit, on: day, calendar: calendar) {
            denom += 1
            if answerValue(
                for: habit.id, on: day, answers: answers, calendar: calendar
            ) == .did {
                did += 1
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
