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

    // Anchor: Apr 2 2026 is a Thursday (Jan 1 2026 = Thu, +91d → same weekday).
    // A 7-day window ending Apr 2: Mar 27 Fri · Sat · Sun · Mon · Tue · Wed · Apr 2 Thu.

    // MARK: - windowConsistency

    func testWindowConsistencyAllDidIs100() {
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 3, 1))
        let answers = (0..<7).map { offset in
            answer(for: h, on: calendar.date(byAdding: .day, value: -offset, to: today)!, .did)
        }
        XCTAssertEqual(
            ProgressMath.windowConsistency(
                habits: [h], answers: answers, today: today, days: 7, calendar: calendar
            ),
            100
        )
    }

    func testWindowConsistencyMixedUnansweredCountsInDenominator() {
        // 4 Did, 2 Missed, 1 unanswered (today) → 4/7 = 57%.
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 3, 1))
        let did = [1, 2, 3, 4].map { offset in
            answer(for: h, on: calendar.date(byAdding: .day, value: -offset, to: today)!, .did)
        }
        let missed = [5, 6].map { offset in
            answer(for: h, on: calendar.date(byAdding: .day, value: -offset, to: today)!, .missed)
        }
        XCTAssertEqual(
            ProgressMath.windowConsistency(
                habits: [h], answers: did + missed, today: today, days: 7, calendar: calendar
            ),
            57
        )
    }

    func testWindowConsistencyIsNilWhenNothingDue() {
        // Sunday · weekdays habit · 1-day window → nothing due.
        let today = date(2026, 1, 11) // Sunday
        let h = habit(schedule: .weekdays, createdAt: date(2026, 1, 1))
        XCTAssertNil(
            ProgressMath.windowConsistency(
                habits: [h], answers: [], today: today, days: 1, calendar: calendar
            )
        )
    }

    func testWindowConsistencyWeeklyCountsOnlyScheduledDays() {
        // Friday-only weekly · 7-day window ending Apr 2 Thu → 1 Friday (Mar 27).
        let today = date(2026, 4, 2)
        let h = habit(schedule: .weekly([.friday]), createdAt: date(2026, 1, 1))
        let a = [answer(for: h, on: date(2026, 3, 27), .did)]
        XCTAssertEqual(
            ProgressMath.windowConsistency(
                habits: [h], answers: a, today: today, days: 7, calendar: calendar
            ),
            100
        )
    }

    func testWindowConsistencyPausedHabitStopsBeingDue() {
        // Daily, paused on Mar 30 → due days in [Mar 27…Apr 2] = Mar 27/28/29.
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
            ProgressMath.windowConsistency(
                habits: [h], answers: a, today: today, days: 7, calendar: calendar
            ),
            100
        )
    }

    func testWindowConsistencyIgnoresDaysBeforeCreatedAt() {
        // createdAt = Mar 31 → due days in [Mar 27…Apr 2] = Mar 31, Apr 1, Apr 2.
        // 2 Did + 1 Missed → 67%.
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 3, 31))
        let a = [
            answer(for: h, on: date(2026, 3, 31), .did),
            answer(for: h, on: date(2026, 4, 1), .did),
            answer(for: h, on: date(2026, 4, 2), .missed)
        ]
        XCTAssertEqual(
            ProgressMath.windowConsistency(
                habits: [h], answers: a, today: today, days: 7, calendar: calendar
            ),
            67
        )
    }

    func testWindowConsistencyTodayUnansweredCountsAgainst() {
        // Daily · 7 days of history · today not answered → 6/7 = 86%.
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 3, 27))
        let a = (1...6).map { offset in
            answer(for: h, on: calendar.date(byAdding: .day, value: -offset, to: today)!, .did)
        }
        XCTAssertEqual(
            ProgressMath.windowConsistency(
                habits: [h], answers: a, today: today, days: 7, calendar: calendar
            ),
            86
        )
    }

    // MARK: - windowChange

    func testWindowChangeRisingIsPositive() {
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
            ProgressMath.windowChange(
                habits: [h], answers: current + previous, today: today, days: 7, calendar: calendar
            ),
            100
        )
    }

    func testWindowChangeNilWhenPreviousHasNothingDue() {
        // Habit created inside current window → previous window is empty.
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 3, 28))
        let current = [
            date(2026, 3, 28), date(2026, 3, 29), date(2026, 3, 30),
            date(2026, 3, 31), date(2026, 4, 1), date(2026, 4, 2)
        ].map { answer(for: h, on: $0, .did) }
        XCTAssertNil(
            ProgressMath.windowChange(
                habits: [h], answers: current, today: today, days: 7, calendar: calendar
            )
        )
    }

    // MARK: - dailySeries

    func testDailySeriesOldestFirst() {
        // Daily · 3 days: Mar 31 Did, Apr 1 Missed, Apr 2 unanswered.
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 3, 1))
        let a = [
            answer(for: h, on: date(2026, 3, 31), .did),
            answer(for: h, on: date(2026, 4, 1), .missed)
        ]
        XCTAssertEqual(
            ProgressMath.dailySeries(
                habits: [h], answers: a, today: today, days: 3, calendar: calendar
            ),
            [100, 0, 0]
        )
    }

    func testDailySeriesNilForDaysWithNothingDue() {
        // Weekdays habit · 3-day window ending Sunday Jan 11:
        // Jan 9 Fri (due) · Jan 10 Sat (nil) · Jan 11 Sun (nil).
        let today = date(2026, 1, 11)
        let h = habit(schedule: .weekdays, createdAt: date(2026, 1, 1))
        let a = [answer(for: h, on: date(2026, 1, 9), .did)]
        XCTAssertEqual(
            ProgressMath.dailySeries(
                habits: [h], answers: a, today: today, days: 3, calendar: calendar
            ),
            [100, nil, nil]
        )
    }

    // MARK: - perHabit (last 14 due days)

    func testPerHabitWeeklyCollects14Mondays() {
        // Monday-only · createdAt Dec 1 2025 (a Monday, well before 14 Mondays
        // back from Apr 2 2026 Thu) → 14 outcomes, oldest first.
        let today = date(2026, 4, 2)
        let h = habit(schedule: .weekly([.monday]), createdAt: date(2025, 12, 1))

        // 14 Mondays ending Mar 30 2026.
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
        // Monday-only · createdAt Jan 1 2026 Thu → first Monday Jan 5 → 13 Mondays through Mar 30.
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
        // Habit created tomorrow → no due days yet.
        let today = date(2026, 4, 2)
        let h = habit(schedule: .daily, createdAt: date(2026, 4, 3))
        let result = ProgressMath.perHabit(
            habit: h, answers: [], today: today, calendar: calendar
        )
        XCTAssertTrue(result.outcomes.isEmpty)
        XCTAssertNil(result.percent)
    }

    func testPerHabitDailyMixOfOutcomesOldestFirst() {
        // Daily · 14 days ending today.
        // Make: Did on day 0 (today) and the last Monday, Missed on day 1, unanswered otherwise.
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
        // Oldest first: indexes 0…11 unanswered, 12 missed, 13 did.
        XCTAssertEqual(result.outcomes.last, .did)
        XCTAssertEqual(result.outcomes[result.outcomes.count - 2], .missed)
        XCTAssertEqual(result.outcomes.prefix(12), ArraySlice(Array(repeating: .unanswered, count: 12)))
        XCTAssertEqual(result.percent, 7) // 1/14 = 7.14 → 7
    }

    func testPerHabitPausedStopsCountingNewDueDays() {
        // Daily, paused Mar 30 → due days in last 14 stop on Mar 29.
        let today = date(2026, 4, 2)
        let h = habit(
            schedule: .daily,
            createdAt: date(2026, 1, 1),
            pausedAt: date(2026, 3, 30)
        )
        let result = ProgressMath.perHabit(
            habit: h, answers: [], today: today, calendar: calendar
        )
        // Walk back: Apr 2 not due, Apr 1 not due, Mar 31 not due, Mar 30 not due,
        // Mar 29 due, Mar 28 due, … collect 14 going back.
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
            ProgressMath.windowConsistency(
                habits: [h], answers: did + missed, today: today, days: 7, calendar: calendar
            ),
            43
        )
    }
}
