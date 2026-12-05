import XCTest
@testable import YouPlus

final class ScheduleRulesTests: XCTestCase {

    // Deterministic calendar: UTC + Monday start-of-week.
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2 // Monday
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

    // MARK: - daily

    func testDailyIsDueEveryDayOnOrAfterCreatedAt() {
        let h = habit(schedule: .daily, createdAt: date(2026, 1, 10))
        for day in 10...17 {
            XCTAssertTrue(
                ScheduleRules.isDue(h, on: date(2026, 1, day), calendar: calendar),
                "daily should be due on Jan \(day)"
            )
        }
    }

    // MARK: - weekdays (Mon–Fri)

    func testWeekdaysIsDueMondayThroughFridayOnly() {
        let h = habit(schedule: .weekdays, createdAt: date(2026, 1, 1))
        // Jan 2026: Mon 5, Tue 6, Wed 7, Thu 8, Fri 9, Sat 10, Sun 11.
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 5), calendar: calendar))  // Mon
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 6), calendar: calendar))  // Tue
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 7), calendar: calendar))  // Wed
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 8), calendar: calendar))  // Thu
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 9), calendar: calendar))  // Fri
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 10), calendar: calendar)) // Sat
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 11), calendar: calendar)) // Sun
    }

    // MARK: - weekly

    func testWeeklyDueOnlyOnSelectedWeekdays() {
        // Mon + Wed + Fri.
        let h = habit(
            schedule: .weekly([.monday, .wednesday, .friday]),
            createdAt: date(2026, 1, 1)
        )
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 5), calendar: calendar))  // Mon
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 6), calendar: calendar)) // Tue
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 7), calendar: calendar))  // Wed
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 8), calendar: calendar)) // Thu
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 9), calendar: calendar))  // Fri
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 10), calendar: calendar))// Sat
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 11), calendar: calendar))// Sun
    }

    func testWeeklyWithSingleDay() {
        let h = habit(schedule: .weekly([.friday]), createdAt: date(2026, 1, 1))
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 9), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 8), calendar: calendar))
    }

    // MARK: - monthly

    func testMonthlyOn15thMatches15thOnly() {
        let h = habit(schedule: .monthly(15), createdAt: date(2026, 1, 1))
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 15), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 14), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 16), calendar: calendar))
    }

    func testMonthly31stFallsOnLastDayInShorterMonths() {
        let h = habit(schedule: .monthly(31), createdAt: date(2023, 1, 1))
        // January has 31 → due Jan 31.
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 31), calendar: calendar))
        // April has 30 → due Apr 30 (not Apr 29).
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 4, 30), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 4, 29), calendar: calendar))
        // February 2026 has 28 → due Feb 28.
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 2, 28), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 2, 27), calendar: calendar))
        // February 2024 (leap) has 29 → due Feb 29.
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2024, 2, 29), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2024, 2, 28), calendar: calendar))
    }

    // MARK: - yearly

    func testYearlyMatchesExactMonthAndDay() {
        let h = habit(schedule: .yearly(month: 7, day: 4), createdAt: date(2026, 1, 1))
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 7, 4), calendar: calendar))
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2027, 7, 4), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 7, 3), calendar: calendar))
    }

    func testYearly29FebFallsOn28FebInNonLeapYear() {
        let h = habit(schedule: .yearly(month: 2, day: 29), createdAt: date(2023, 1, 1))
        // 2024 is a leap year → due 29 Feb.
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2024, 2, 29), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2024, 2, 28), calendar: calendar))
        // 2026 is not → falls back to 28 Feb (last day of Feb).
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 2, 28), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 2, 27), calendar: calendar))
    }

    // MARK: - everyNDays

    func testEveryNDaysCountedFromCreatedAt() {
        // Every 3 days, created Jan 10.
        let h = habit(schedule: .everyNDays(3), createdAt: date(2026, 1, 10))
        // Due on day 0, 3, 6, 9, 12…
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 10), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 11), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 12), calendar: calendar))
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 13), calendar: calendar))
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 16), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 17), calendar: calendar))
    }

    func testEveryNDaysWithN2() {
        let h = habit(schedule: .everyNDays(2), createdAt: date(2026, 3, 1))
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 3, 1), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 3, 2), calendar: calendar))
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 3, 3), calendar: calendar))
    }

    // MARK: - before createdAt

    func testNothingIsDueBeforeCreatedAt() {
        let created = date(2026, 6, 15)
        let d = habit(schedule: .daily, createdAt: created)
        XCTAssertFalse(ScheduleRules.isDue(d, on: date(2026, 6, 14), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(d, on: date(2026, 1, 1), calendar: calendar))

        let w = habit(schedule: .weekdays, createdAt: created)
        // Jun 12 2026 is a Friday, i.e. a weekday — but before createdAt.
        XCTAssertFalse(ScheduleRules.isDue(w, on: date(2026, 6, 12), calendar: calendar))

        let m = habit(schedule: .monthly(1), createdAt: created)
        XCTAssertFalse(ScheduleRules.isDue(m, on: date(2026, 6, 1), calendar: calendar))

        let e = habit(schedule: .everyNDays(2), createdAt: created)
        XCTAssertFalse(ScheduleRules.isDue(e, on: date(2026, 6, 13), calendar: calendar))
    }

    func testCreatedAtDayItselfCounts() {
        let h = habit(schedule: .daily, createdAt: date(2026, 6, 15))
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 6, 15), calendar: calendar))
    }

    // MARK: - paused

    func testNothingIsDueWhilePaused() {
        let h = habit(
            schedule: .daily,
            createdAt: date(2026, 1, 1),
            pausedAt: date(2026, 2, 1)
        )
        // On or after pause → not due.
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 2, 1), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 2, 15), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 3, 10), calendar: calendar))
        // Before pause → still due.
        XCTAssertTrue(ScheduleRules.isDue(h, on: date(2026, 1, 31), calendar: calendar))
    }

    func testPausedOverridesSchedule() {
        // Weekdays habit paused on a weekday — still not due.
        let h = habit(
            schedule: .weekdays,
            createdAt: date(2026, 1, 1),
            pausedAt: date(2026, 1, 5)
        )
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 6), calendar: calendar))
    }

    func testPausedThenScheduleMatchingDayStillNotDue() {
        // Weekly Friday, paused the day before a Friday.
        let h = habit(
            schedule: .weekly([.friday]),
            createdAt: date(2026, 1, 1),
            pausedAt: date(2026, 1, 8) // Thu
        )
        // The Fri that falls after pause must be suppressed, even though the
        // schedule matches.
        XCTAssertFalse(ScheduleRules.isDue(h, on: date(2026, 1, 9), calendar: calendar))
    }

    // MARK: - start date in the future

    func testStartDateInFutureSuppressesAllSchedules() {
        // "today" for these assertions is 2026-06-01.
        let today = date(2026, 6, 1)
        let futureStart = date(2026, 6, 15)

        // Daily
        let d = habit(schedule: .daily, createdAt: futureStart)
        XCTAssertFalse(ScheduleRules.isDue(d, on: today, calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(d, on: date(2026, 6, 14), calendar: calendar))
        // Starts on its start date.
        XCTAssertTrue(ScheduleRules.isDue(d, on: futureStart, calendar: calendar))
        XCTAssertTrue(ScheduleRules.isDue(d, on: date(2026, 6, 16), calendar: calendar))

        // Weekly: 15 Jun 2026 is a Monday. A Mon-only weekly habit starting
        // then must not be due on earlier Mondays.
        let w = habit(schedule: .weekly([.monday]), createdAt: futureStart)
        XCTAssertFalse(ScheduleRules.isDue(w, on: date(2026, 6, 8), calendar: calendar))  // prior Mon
        XCTAssertTrue(ScheduleRules.isDue(w, on: futureStart, calendar: calendar))       // start Mon
        XCTAssertTrue(ScheduleRules.isDue(w, on: date(2026, 6, 22), calendar: calendar)) // next Mon

        // Monthly 31st: habit starts 15 Jun 2026, so it must not be due on
        // 31 May 2026 even though the schedule matches.
        let m = habit(schedule: .monthly(31), createdAt: futureStart)
        XCTAssertFalse(ScheduleRules.isDue(m, on: date(2026, 5, 31), calendar: calendar))
        XCTAssertTrue(ScheduleRules.isDue(m, on: date(2026, 6, 30), calendar: calendar))
        XCTAssertTrue(ScheduleRules.isDue(m, on: date(2026, 7, 31), calendar: calendar))

        // Every N days: counting starts from the start date, not earlier.
        let e = habit(schedule: .everyNDays(3), createdAt: futureStart)
        XCTAssertFalse(ScheduleRules.isDue(e, on: date(2026, 6, 12), calendar: calendar))
        XCTAssertFalse(ScheduleRules.isDue(e, on: date(2026, 6, 14), calendar: calendar))
        XCTAssertTrue(ScheduleRules.isDue(e, on: futureStart, calendar: calendar))
        XCTAssertTrue(ScheduleRules.isDue(e, on: date(2026, 6, 18), calendar: calendar))
    }
}
