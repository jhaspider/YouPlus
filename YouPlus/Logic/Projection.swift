import Foundation

/// SPEC §3 "Projection" ("Where you're headed"). Pure functions over
/// `[Habit] + [Answer] + today`.
///
/// A habit is **automatic** when at least 30 Dids fell in its last 40 due
/// days. If not, we project the date it would reach that threshold if the
/// current 14-day rate holds. Habits under 45% are **side quests**.
enum Projection {
    /// Automatic threshold (SPEC §3): 30 Dids in the last 40 due days.
    static let automaticWindow = 40
    static let automaticThreshold = 30

    /// What this habit's trajectory looks like right now.
    struct HabitFit: Equatable, Sendable {
        let habit: Habit
        /// Did rate over last 14 due days, 0…1. Nil when no due days yet.
        let recentRate: Double?
        /// True when at least `automaticThreshold` of the last `automaticWindow`
        /// due days are Did.
        let isAutomatic: Bool
        /// Date the habit would first hit the threshold if the current rate
        /// holds. Nil when it's already automatic, when the rate is too low to
        /// ever reach it, or when there aren't enough due days to estimate.
        let automaticBy: Date?
        /// True when `recentRate` is below 45% — a "side quest" (SPEC §3).
        let isSideQuest: Bool
    }

    /// Rolled-up summary used by Day done and Progress.
    struct Summary: Equatable, Sendable {
        let fits: [HabitFit]
        /// Habit with the highest recent rate (ties broken by sortOrder). Nil
        /// when no habit has any outcomes yet.
        let bestHabitName: String?
        /// Habit with the lowest recent rate; used in the plain fallback line.
        let weakestHabitName: String?
        /// Last day of the month following `today` — the "{end of next month}"
        /// slot in the fallback line.
        let endOfNextMonth: Date
    }

    static func summary(
        habits: [Habit],
        answers: [Answer],
        today: Date = .now,
        calendar: Calendar = .current
    ) -> Summary {
        let fits = habits.map { habit in
            fit(habit: habit, answers: answers, today: today, calendar: calendar)
        }
        let withRate = fits.filter { $0.recentRate != nil }
        let best = withRate.max { a, b in
            if a.recentRate! != b.recentRate! { return a.recentRate! < b.recentRate! }
            return a.habit.sortOrder > b.habit.sortOrder // earlier sortOrder wins ties
        }
        let weakest = withRate.min { a, b in
            if a.recentRate! != b.recentRate! { return a.recentRate! < b.recentRate! }
            return a.habit.sortOrder < b.habit.sortOrder // earlier sortOrder wins ties
        }
        return Summary(
            fits: fits,
            bestHabitName: best?.habit.name,
            weakestHabitName: weakest?.habit.name,
            endOfNextMonth: endOfNextMonth(after: today, calendar: calendar)
        )
    }

    /// Plain fallback line (SPEC §3): "At this pace, by {end of next month}:
    /// {best habit} becomes automatic. {weakest habit} needs work." Falls
    /// back to a quieter line when there isn't enough data for either name.
    static func plainLine(
        summary: Summary,
        calendar: Calendar = .current
    ) -> String {
        let monthLabel = monthEndLabel(summary.endOfNextMonth, calendar: calendar)
        switch (summary.bestHabitName, summary.weakestHabitName) {
        case let (best?, weak?) where best != weak:
            return "At this pace, by \(monthLabel): \(best) becomes automatic. \(weak) needs work."
        case let (best?, _):
            return "At this pace, by \(monthLabel): \(best) is on track."
        case (nil, let weak?):
            return "\(weak) needs a few more nights before a line shows up."
        case (nil, nil):
            return "A few more nights and you'll see a line forming."
        }
    }

    // MARK: - per habit

    static func fit(
        habit: Habit,
        answers: [Answer],
        today: Date,
        calendar: Calendar
    ) -> HabitFit {
        let (did14, due14) = outcomesWindow(
            habit: habit, answers: answers, upTo: today,
            maxDueDays: 14, calendar: calendar
        )
        let (did40, _) = outcomesWindow(
            habit: habit, answers: answers, upTo: today,
            maxDueDays: automaticWindow, calendar: calendar
        )
        let recentRate: Double? = due14 > 0 ? Double(did14) / Double(due14) : nil
        let isAutomatic = did40 >= automaticThreshold
        let projectedDate: Date? = isAutomatic
            ? nil
            : projectAutomaticDate(
                habit: habit, answers: answers, today: today,
                did40: did40, calendar: calendar
            )
        let isSideQuest = (recentRate ?? 1) < 0.45
        return HabitFit(
            habit: habit,
            recentRate: recentRate,
            isAutomatic: isAutomatic,
            automaticBy: projectedDate,
            isSideQuest: isSideQuest
        )
    }

    // MARK: - automatic-date projection

    /// Walks forward day by day, assuming the habit's current 14-day rate
    /// holds, and returns the first day a 40-due-day sliding window contains
    /// `automaticThreshold` Dids. Returns nil when the rate is too low to
    /// ever get there — specifically, `rate < 30/40 = 0.75`.
    private static func projectAutomaticDate(
        habit: Habit,
        answers: [Answer],
        today: Date,
        did40: Int,
        calendar: Calendar
    ) -> Date? {
        let (did14, due14) = outcomesWindow(
            habit: habit, answers: answers, upTo: today,
            maxDueDays: 14, calendar: calendar
        )
        guard due14 > 0 else { return nil }
        let rate = Double(did14) / Double(due14)
        let threshold = Double(automaticThreshold) / Double(automaticWindow)
        guard rate >= threshold else { return nil }

        // Start from the existing 40-window state; advance one simulated due
        // day at a time. Each simulated due day contributes `rate` Dids on
        // average. Oldest Did drops out when the window rolls past 40 days.
        // Simpler approximation: linear walk of due-day counts.
        //
        // dids_after_k = did40 + k * rate - k * (did40 / 40)   // old dropouts
        //             = did40 + k * (rate - did40/40)
        // Solve for k when dids_after_k = 30.
        let currentFractionDid40 = Double(did40) / Double(automaticWindow)
        let perDayGrowth = rate - currentFractionDid40
        guard perDayGrowth > 0 else {
            // Already at or above 30 → handled by isAutomatic in caller.
            // Below 30 with no growth → never reaches it.
            return nil
        }
        let needed = Double(automaticThreshold) - Double(did40)
        guard needed > 0 else { return today }
        let simulatedDueDays = Int((needed / perDayGrowth).rounded(.up))

        // Translate "simulatedDueDays" into calendar days using how often the
        // habit is due (avg over last 14 days). For daily habits, due-per-day
        // = 1.0. For weekdays, 5/7. Etc.
        let dueDensity = densityOfDueDays(
            habit: habit, upTo: today, maxDays: 40, calendar: calendar
        )
        guard dueDensity > 0 else { return nil }
        let calendarDaysNeeded = Int((Double(simulatedDueDays) / dueDensity).rounded(.up))
        let startOfToday = calendar.startOfDay(for: today)
        return calendar.date(byAdding: .day, value: calendarDaysNeeded, to: startOfToday)
    }

    /// Fraction of recent days that were due — e.g. daily → 1.0, weekdays → 5/7.
    private static func densityOfDueDays(
        habit: Habit, upTo today: Date, maxDays: Int, calendar: Calendar
    ) -> Double {
        let todayStart = calendar.startOfDay(for: today)
        var due = 0
        for offset in 0..<maxDays {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: todayStart) else { continue }
            if ScheduleRules.isDue(habit, on: day, calendar: calendar) { due += 1 }
        }
        return Double(due) / Double(maxDays)
    }

    // MARK: - last-N-due-day Did count

    /// Walks back from `today` through due days for `habit`, up to
    /// `maxDueDays`, and returns (Dids, dueDays-collected). Stops at the
    /// habit's effective start date.
    private static func outcomesWindow(
        habit: Habit, answers: [Answer], upTo today: Date,
        maxDueDays: Int, calendar: Calendar
    ) -> (did: Int, due: Int) {
        let todayStart = calendar.startOfDay(for: today)
        let startDay = calendar.startOfDay(for: habit.effectiveStartDate)
        let answerMap = answersByDay(for: habit.id, answers: answers, calendar: calendar)
        var did = 0
        var due = 0
        var cursor: Date? = todayStart
        while due < maxDueDays, let day = cursor, day >= startDay {
            if ScheduleRules.isDue(habit, on: day, calendar: calendar) {
                due += 1
                if answerMap[day] == .did { did += 1 }
            }
            cursor = calendar.date(byAdding: .day, value: -1, to: day)
        }
        return (did, due)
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

    // MARK: - date helpers

    private static func endOfNextMonth(after today: Date, calendar: Calendar) -> Date {
        guard let firstOfThisMonth = calendar.date(
            from: calendar.dateComponents([.year, .month], from: today)
        ), let firstOfMonthAfterNext = calendar.date(
            byAdding: .month, value: 2, to: firstOfThisMonth
        ), let endOfNext = calendar.date(
            byAdding: .day, value: -1, to: firstOfMonthAfterNext
        ) else { return today }
        return endOfNext
    }

    private static func monthEndLabel(_ date: Date, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "d MMM"
        return formatter.string(from: date)
    }
}
