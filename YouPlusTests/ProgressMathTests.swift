import XCTest
@testable import YouPlus

@MainActor
final class ProgressMathTests: XCTestCase {

    // Deterministic calendar: UTC + Monday-first.
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d))!
    }

    private func habit(
        schedule: Schedule,
        createdAt: Date,
        pausedAt: Date? = nil
    ) -> Habit {
        Habit(
            name: "Test",
            icon: "star",
            color: .teal,
            benefit: nil,
            question: "?",
            schedule: schedule,
            time: nil,
            createdAt: createdAt,
            pausedAt: pausedAt,
            sortOrder: 0
        )
    }

    private func answer(for habit: Habit, on day: Date, _ value: AnswerValue) -> Answer {
        Answer(habitId: habit.id, day: calendar.startOfDay(for: day), value: value)
    }

    // Anchor: Apr 2 2026 is a Thursday. "This week" window = last 7 days
    // ending Apr 2 = Mar 27 Fri → Apr 2 Thu.

    // MARK: - periodConsistency (Week)

    func testWeekConsistencyAllDidIs100() {
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 3, 1))
        let answers = (0..<7).map { offset in
            answer(for: h, on: calendar.date(byAdding: .day, value: -offset, to: today)!, .did)
        }
        XCTAssertEqual(
            ProgressMath.periodConsistency(
                period: .week, habits: [h], answers: answers,
                today: today, calendar: calendar
            ),
            100
        )
    }

    func testWeekConsistencyMixedUnansweredCountsInDenominator() {
        // 4 Did, 2 Missed, 1 unanswered → 4/7 = 57%.
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 3, 1))
        let did = [1, 2, 3, 4].map { offset in
            answer(for: h, on: calendar.date(byAdding: .day, value: -offset, to: today)!, .did)
        }
        let missed = [5, 6].map { offset in
            answer(for: h, on: calendar.date(byAdding: .day, value: -offset, to: today)!, .missed)
        }
        XCTAssertEqual(
            ProgressMath.periodConsistency(
                period: .week, habits: [h], answers: did + missed,
                today: today, calendar: calendar
            ),
            57
        )
    }

    func testWeekConsistencyWeeklyCountsOnlyScheduledDays() {
        // Friday-only · 7-day window ending Apr 2 Thu → 1 Friday (Mar 27).
        let today = date(2026, 4, 2)
        let h = habit(schedule: .weekly([.friday]), createdAt: date(2026, 1, 1))
        let a = [answer(for: h, on: date(2026, 3, 27), .did)]
        XCTAssertEqual(
            ProgressMath.periodConsistency(
                period: .week, habits: [h], answers: a,
                today: today, calendar: calendar
            ),
            100
        )
    }

    func testWeekConsistencyPausedHabitStopsBeingDue() {
        // Daily paused Mar 30 → due days in [Mar 27…Apr 2] = Mar 27/28/29.
        let today = date(2026, 4, 2)
        let h = habit(
            schedule: .daily,
            createdAt: date(2026, 1, 1),
            pausedAt: date(2026, 3, 30)
        )
        let a = [
            answer(for: h, on: date(2026, 3, 27), .did),
            answer(for: h, on: date(2026, 3, 28), .did),
            answer(for: h, on: date(2026, 3, 29), .did)
        ]
        XCTAssertEqual(
            ProgressMath.periodConsistency(
                period: .week, habits: [h], answers: a,
                today: today, calendar: calendar
            ),
            100
        )
    }

    // MARK: - periodConsistency (Month, Year)

    func testMonthConsistencyUsesMonthToDate() {
        // today = 15 Apr 2026. "This month" = Apr 1…Apr 15 = 15 due days.
        // 10 Did → 67%.
        let today = date(2026, 4, 15)
        let h = habit(schedule: .daily, createdAt: date(2026, 1, 1))
        let didDays = (1...10).map { answer(for: h, on: date(2026, 4, $0), .did) }
        let missedDays = (11...15).map { answer(for: h, on: date(2026, 4, $0), .missed) }
        XCTAssertEqual(
            ProgressMath.periodConsistency(
                period: .month, habits: [h], answers: didDays + missedDays,
                today: today, calendar: calendar
            ),
            67
        )
    }

    func testYearConsistencyUsesJanuaryToToday() {
        // today = 15 Feb 2026. "This year" = Jan 1 … Feb 15 = 46 due days.
        // 23 Did → 50%.
        let today = date(2026, 2, 15)
        let h = habit(schedule: .daily, createdAt: date(2026, 1, 1))
        var answers: [Answer] = []
        for day in 1...23 {
            let d = calendar.date(byAdding: .day, value: day - 1, to: date(2026, 1, 1))!
            answers.append(answer(for: h, on: d, .did))
        }
        for day in 24...46 {
            let d = calendar.date(byAdding: .day, value: day - 1, to: date(2026, 1, 1))!
            answers.append(answer(for: h, on: d, .missed))
        }
        XCTAssertEqual(
            ProgressMath.periodConsistency(
                period: .year, habits: [h], answers: answers,
                today: today, calendar: calendar
            ),
            50
        )
    }

    // MARK: - periodChange

    func testWeekChangeRisingIsPositive() {
        // Previous 7d all Missed, current 7d all Did → +100.
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 3, 1))
        let current = (0..<7).map { offset in
            answer(for: h, on: calendar.date(byAdding: .day, value: -offset, to: today)!, .did)
        }
        let previous = (7..<14).map { offset in
            answer(for: h, on: calendar.date(byAdding: .day, value: -offset, to: today)!, .missed)
        }
        XCTAssertEqual(
            ProgressMath.periodChange(
                period: .week, habits: [h], answers: current + previous,
                today: today, calendar: calendar
            ),
            100
        )
    }

    func testWeekChangeNilWhenPreviousHasNothingDue() {
        // Habit created inside current window → previous window is empty.
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 3, 28))
        let current = [
            date(2026, 3, 28), date(2026, 3, 29), date(2026, 3, 30),
            date(2026, 3, 31), date(2026, 4, 1), date(2026, 4, 2)
        ].map { answer(for: h, on: $0, .did) }
        XCTAssertNil(
            ProgressMath.periodChange(
                period: .week, habits: [h], answers: current,
                today: today, calendar: calendar
            )
        )
    }

    func testMonthChangeComparesToLastMonth() {
        // today = 5 Apr 2026. Current month-to-date = 5 Did → 100%.
        // Last month (whole of March): 15 Did + 16 Missed → 48%.
        // Change = 100 − 48 = 52.
        let today = date(2026, 4, 5)
        let h = habit(schedule: .daily, createdAt: date(2026, 1, 1))

        var answers: [Answer] = []
        answers += (1...5).map { answer(for: h, on: date(2026, 4, $0), .did) }
        answers += (1...15).map { answer(for: h, on: date(2026, 3, $0), .did) }
        answers += (16...31).map { answer(for: h, on: date(2026, 3, $0), .missed) }

        XCTAssertEqual(
            ProgressMath.periodChange(
                period: .month, habits: [h], answers: answers,
                today: today, calendar: calendar
            ),
            52
        )
    }

    func testYearChangeComparesCurrentMonthToJanuary() {
        // today = 15 Apr 2026. Jan (whole): 15 Did / 16 Missed → 48%.
        // Apr month-to-date (1…15): 10 Did / 5 Missed → 67%.
        // Change = 67 − 48 = 19. SPEC §3: "Year: this month vs January".
        let today = date(2026, 4, 15)
        let h = habit(schedule: .daily, createdAt: date(2026, 1, 1))

        var answers: [Answer] = []
        answers += (1...15).map { answer(for: h, on: date(2026, 1, $0), .did) }
        answers += (16...31).map { answer(for: h, on: date(2026, 1, $0), .missed) }
        answers += (1...10).map { answer(for: h, on: date(2026, 4, $0), .did) }
        answers += (11...15).map { answer(for: h, on: date(2026, 4, $0), .missed) }

        XCTAssertEqual(
            ProgressMath.periodChange(
                period: .year, habits: [h], answers: answers,
                today: today, calendar: calendar
            ),
            19
        )
    }

    // MARK: - periodBars

    func testWeekBarsSevenBarsEndingOnToday() {
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 1, 1))
        let a = (0..<7).map { offset in
            answer(for: h, on: calendar.date(byAdding: .day, value: -offset, to: today)!,
                   offset == 0 ? .missed : .did)
        }

        let bars = ProgressMath.periodBars(
            period: .week, habits: [h], answers: a,
            today: today, calendar: calendar
        )
        XCTAssertEqual(bars.count, 7)
        XCTAssertEqual(bars.first?.date, date(2026, 3, 27))
        XCTAssertEqual(bars.last?.date, date(2026, 4, 2))
        // Latest bar is Missed → 0%.
        XCTAssertEqual(bars.last?.percent, 0)
        XCTAssertEqual(bars.last?.didCount, 0)
        XCTAssertEqual(bars.last?.dueCount, 1)
        // First bar is Did → 100%.
        XCTAssertEqual(bars.first?.percent, 100)
    }

    func testWeekBarsNilPercentWhenNothingDue() {
        // Weekdays habit · bar for Saturday Jan 10 → nothing due.
        let today = date(2026, 1, 11) // Sunday
        let h = habit(schedule: .weekdays, createdAt: date(2026, 1, 1))

        let bars = ProgressMath.periodBars(
            period: .week, habits: [h], answers: [],
            today: today, calendar: calendar
        )
        // Sun Jan 11 → due count 0; Jan 10 Sat → 0; Jan 9 Fri → due.
        XCTAssertEqual(bars.count, 7)
        XCTAssertEqual(bars.last?.date, date(2026, 1, 11))
        XCTAssertEqual(bars.last?.percent, nil)
        XCTAssertEqual(bars.last?.dueCount, 0)
    }

    func testMonthBarsRunFromFirstToToday() {
        let today = date(2026, 4, 5)
        let h = habit(schedule: .daily, createdAt: date(2026, 1, 1))
        let bars = ProgressMath.periodBars(
            period: .month, habits: [h], answers: [],
            today: today, calendar: calendar
        )
        XCTAssertEqual(bars.count, 5)
        XCTAssertEqual(bars.first?.date, date(2026, 4, 1))
        XCTAssertEqual(bars.last?.date, date(2026, 4, 5))
    }

    func testYearBarsOneBarPerMonthThroughCurrentMonth() {
        // today = 15 Apr 2026 → 4 bars (Jan, Feb, Mar, Apr).
        let today = date(2026, 4, 15)
        let h = habit(schedule: .daily, createdAt: date(2026, 1, 1))

        // Give January 20 Did / 11 Missed = 65%.
        var answers: [Answer] = []
        answers += (1...20).map { answer(for: h, on: date(2026, 1, $0), .did) }
        answers += (21...31).map { answer(for: h, on: date(2026, 1, $0), .missed) }

        let bars = ProgressMath.periodBars(
            period: .year, habits: [h], answers: answers,
            today: today, calendar: calendar
        )
        XCTAssertEqual(bars.count, 4)
        XCTAssertEqual(bars[0].date, date(2026, 1, 1))
        XCTAssertEqual(bars[1].date, date(2026, 2, 1))
        XCTAssertEqual(bars[2].date, date(2026, 3, 1))
        XCTAssertEqual(bars[3].date, date(2026, 4, 1))
        XCTAssertEqual(bars[0].percent, 65)
        XCTAssertEqual(bars[0].didCount, 20)
        XCTAssertEqual(bars[0].dueCount, 31)
        // April bar runs 1…15 with no answers → 0%.
        XCTAssertEqual(bars[3].percent, 0)
        XCTAssertEqual(bars[3].didCount, 0)
        XCTAssertEqual(bars[3].dueCount, 15)
    }

    // MARK: - perHabit (last 14 due days)

    func testPerHabitWeeklyCollects14Mondays() {
        // Monday-only · createdAt Dec 1 2025 (Monday) → 14 Mondays ending Mar 30 2026.
        let today = date(2026, 4, 2)
        let h = habit(schedule: .weekly([.monday]), createdAt: date(2025, 12, 1))

        let mondays: [Date] = [
            date(2025, 12, 29),
            date(2026, 1, 5), date(2026, 1, 12), date(2026, 1, 19), date(2026, 1, 26),
            date(2026, 2, 2), date(2026, 2, 9), date(2026, 2, 16), date(2026, 2, 23),
            date(2026, 3, 2), date(2026, 3, 9), date(2026, 3, 16), date(2026, 3, 23),
            date(2026, 3, 30)
        ]
        let a = mondays.map { answer(for: h, on: $0, .did) }

        let result = ProgressMath.perHabit(
            habit: h, answers: a, today: today, calendar: calendar
        )
        XCTAssertEqual(result.outcomes.count, 14)
        XCTAssertEqual(result.outcomes, Array(repeating: .did, count: 14))
        XCTAssertEqual(result.percent, 100)
    }

    func testPerHabitNewWeeklyHasFewerThan14() {
        let today = date(2026, 4, 2)
        let h = habit(schedule: .weekly([.monday]), createdAt: date(2026, 1, 1))
        let result = ProgressMath.perHabit(
            habit: h, answers: [], today: today, calendar: calendar
        )
        XCTAssertEqual(result.outcomes.count, 13)
        XCTAssertEqual(result.outcomes, Array(repeating: .unanswered, count: 13))
        XCTAssertEqual(result.percent, 0)
    }

    func testPerHabitEmptyWhenHabitNotYetDue() {
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 4, 3))
        let result = ProgressMath.perHabit(
            habit: h, answers: [], today: today, calendar: calendar
        )
        XCTAssertTrue(result.outcomes.isEmpty)
        XCTAssertNil(result.percent)
    }

    func testPerHabitDailyMixOfOutcomesOldestFirst() {
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 1, 1))
        let a = [
            answer(for: h, on: today, .did),
            answer(for: h, on: calendar.date(byAdding: .day, value: -1, to: today)!, .missed)
        ]
        let result = ProgressMath.perHabit(
            habit: h, answers: a, today: today, calendar: calendar
        )
        XCTAssertEqual(result.outcomes.count, 14)
        XCTAssertEqual(result.outcomes.last, .did)
        XCTAssertEqual(result.outcomes[result.outcomes.count - 2], .missed)
        XCTAssertEqual(result.outcomes.prefix(12), ArraySlice(Array(repeating: .unanswered, count: 12)))
        XCTAssertEqual(result.percent, 7) // 1/14 = 7.14 → 7
    }

    func testPerHabitPausedStopsCountingNewDueDays() {
        let today = date(2026, 4, 2)
        let h = habit(
            schedule: .daily,
            createdAt: date(2026, 1, 1),
            pausedAt: date(2026, 3, 30)
        )
        let result = ProgressMath.perHabit(
            habit: h, answers: [], today: today, calendar: calendar
        )
        XCTAssertEqual(result.outcomes.count, 14)
        XCTAssertEqual(result.outcomes, Array(repeating: .unanswered, count: 14))
    }

    // MARK: - outcomeBand

    func testOutcomeBandBoundaries() {
        XCTAssertEqual(ProgressMath.outcomeBand(percent: 100), .likelyFeelingIt)
        XCTAssertEqual(ProgressMath.outcomeBand(percent: 70),  .likelyFeelingIt)
        XCTAssertEqual(ProgressMath.outcomeBand(percent: 69),  .startingToShow)
        XCTAssertEqual(ProgressMath.outcomeBand(percent: 45),  .startingToShow)
        XCTAssertEqual(ProgressMath.outcomeBand(percent: 44),  .needsMore)
        XCTAssertEqual(ProgressMath.outcomeBand(percent: 0),   .needsMore)
        XCTAssertNil(ProgressMath.outcomeBand(percent: nil))
    }

    // MARK: - rounding

    func testRoundingUses3Over7Is43() {
        // 3/7 = 42.857 → rounds to 43.
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 3, 1))
        let did = [1, 3, 5].map { offset in
            answer(for: h, on: calendar.date(byAdding: .day, value: -offset, to: today)!, .did)
        }
        let missed = [0, 2, 4, 6].map { offset in
            answer(for: h, on: calendar.date(byAdding: .day, value: -offset, to: today)!, .missed)
        }
        XCTAssertEqual(
            ProgressMath.periodConsistency(
                period: .week, habits: [h], answers: did + missed,
                today: today, calendar: calendar
            ),
            43
        )
    }

    // MARK: - ProgressPeriod cycle & labels

    func testPeriodCycle() {
        XCTAssertEqual(ProgressPeriod.week.next, .month)
        XCTAssertEqual(ProgressPeriod.month.next, .year)
        XCTAssertEqual(ProgressPeriod.year.next, .week)
    }

    func testPeriodSubheadsUseLiveMonthName() {
        let nov15 = date(2026, 11, 15)
        XCTAssertEqual(
            ProgressPeriod.week.subheadPhrase(today: nov15, calendar: calendar),
            "of habits done this week"
        )
        XCTAssertEqual(
            ProgressPeriod.month.subheadPhrase(today: nov15, calendar: calendar),
            "of habits done in November"
        )
        XCTAssertEqual(
            ProgressPeriod.year.subheadPhrase(today: nov15, calendar: calendar),
            "of habits done since January"
        )
    }

    func testPeriodChangeSuffixesUseLastMonthName() {
        let nov15 = date(2026, 11, 15)
        XCTAssertEqual(
            ProgressPeriod.week.changeSuffix(today: nov15, calendar: calendar),
            "vs last week"
        )
        XCTAssertEqual(
            ProgressPeriod.month.changeSuffix(today: nov15, calendar: calendar),
            "vs October"
        )
        XCTAssertEqual(
            ProgressPeriod.year.changeSuffix(today: nov15, calendar: calendar),
            "since January"
        )
    }
}
