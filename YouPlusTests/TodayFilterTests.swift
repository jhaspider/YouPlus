import XCTest
@testable import YouPlus

@MainActor
final class TodayFilterTests: XCTestCase {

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
        name: String,
        schedule: Schedule,
        createdAt: Date,
        pausedAt: Date? = nil,
        sortOrder: Int
    ) -> Habit {
        Habit(
            name: name,
            icon: "star",
            color: .teal,
            benefit: nil,
            question: "?",
            schedule: schedule,
            time: nil,
            createdAt: createdAt,
            pausedAt: pausedAt,
            sortOrder: sortOrder
        )
    }

    // MARK: - which habits show today

    func testOnlyDueHabitsAreShown() {
        // Fri Jan 9, 2026 — a weekday.
        let today = date(2026, 1, 9)
        let mondayFriday = habit(
            name: "Mondays only",
            schedule: .weekly([.monday]),
            createdAt: date(2026, 1, 1),
            sortOrder: 0
        )
        let daily = habit(
            name: "Walk",
            schedule: .daily,
            createdAt: date(2026, 1, 1),
            sortOrder: 1
        )
        let weekdays = habit(
            name: "Read",
            schedule: .weekdays,
            createdAt: date(2026, 1, 1),
            sortOrder: 2
        )
        let fridays = habit(
            name: "Call family",
            schedule: .weekly([.friday]),
            createdAt: date(2026, 1, 1),
            sortOrder: 3
        )
        let futureHabit = habit(
            name: "Not created yet",
            schedule: .daily,
            createdAt: date(2026, 1, 10),
            sortOrder: 4
        )
        let paused = habit(
            name: "Paused one",
            schedule: .daily,
            createdAt: date(2026, 1, 1),
            pausedAt: date(2026, 1, 5),
            sortOrder: 5
        )

        let due = TodayFilter.habitsDueToday(
            [mondayFriday, daily, weekdays, fridays, futureHabit, paused],
            on: today,
            calendar: calendar
        )

        XCTAssertEqual(due.map(\.name), ["Walk", "Read", "Call family"])
    }

    // MARK: - sort order

    func testDailyHabitsSortBeforeOthersThenBySortOrder() {
        let today = date(2026, 1, 9) // Friday
        // Interleaved sortOrder: a non-daily comes first in sortOrder, then two dailies,
        // then another non-daily. Dailies should still land first.
        let items = [
            habit(name: "Fri thing", schedule: .weekly([.friday]), createdAt: date(2026, 1, 1), sortOrder: 0),
            habit(name: "Walk",      schedule: .daily,             createdAt: date(2026, 1, 1), sortOrder: 1),
            habit(name: "Sleep",     schedule: .daily,             createdAt: date(2026, 1, 1), sortOrder: 2),
            habit(name: "Weekdays",  schedule: .weekdays,          createdAt: date(2026, 1, 1), sortOrder: 3)
        ]

        let due = TodayFilter.habitsDueToday(items, on: today, calendar: calendar)
        XCTAssertEqual(due.map(\.name), ["Walk", "Sleep", "Fri thing", "Weekdays"])
    }

    func testEmptyWhenNothingDue() {
        let today = date(2026, 1, 10) // Saturday
        let mon = habit(name: "Mondays", schedule: .weekly([.monday]),
                        createdAt: date(2026, 1, 1), sortOrder: 0)
        let weekdays = habit(name: "Weekdays", schedule: .weekdays,
                             createdAt: date(2026, 1, 1), sortOrder: 1)
        XCTAssertEqual(TodayFilter.habitsDueToday([mon, weekdays], on: today, calendar: calendar).count, 0)
    }

    // MARK: - day number and week position

    func testDayNumberIsOneOnFirstLaunch() {
        let today = date(2026, 1, 9)
        XCTAssertEqual(
            DayProgress.dayNumber(answers: [], today: today, calendar: calendar),
            1
        )
    }

    func testDayNumberCountsAnsweredDaysPlusTodayIfNotAnswered() {
        let today = date(2026, 1, 10)
        let habitId = UUID()
        let answers = [
            Answer(habitId: habitId, day: date(2026, 1, 7), value: .did),
            Answer(habitId: habitId, day: date(2026, 1, 8), value: .missed),
            Answer(habitId: habitId, day: date(2026, 1, 8), value: .missed)  // dup day → still 1
        ]
        XCTAssertEqual(
            DayProgress.dayNumber(answers: answers, today: today, calendar: calendar),
            3,
            "2 distinct answered days + 1 for today (not yet answered)"
        )
    }

    func testDayNumberDoesNotAddOneIfTodayIsAnswered() {
        let today = date(2026, 1, 10)
        let habitId = UUID()
        let answers = [
            Answer(habitId: habitId, day: date(2026, 1, 9), value: .did),
            Answer(habitId: habitId, day: today, value: .did)
        ]
        XCTAssertEqual(
            DayProgress.dayNumber(answers: answers, today: today, calendar: calendar),
            2
        )
    }

    func testWeekPositionCountsDistinctAnsweredDaysInCurrentWeek() {
        // Fri Jan 9, 2026. Week (Mon-first) is Jan 5–11.
        let today = date(2026, 1, 9)
        let habitA = UUID()
        let habitB = UUID()
        let answers = [
            // Earlier week — ignored.
            Answer(habitId: habitA, day: date(2025, 12, 30), value: .did),
            // This week: Mon, Tue (two habits same day), Thu
            Answer(habitId: habitA, day: date(2026, 1, 5), value: .did),
            Answer(habitId: habitA, day: date(2026, 1, 6), value: .did),
            Answer(habitId: habitB, day: date(2026, 1, 6), value: .did),
            Answer(habitId: habitA, day: date(2026, 1, 8), value: .missed)
        ]
        XCTAssertEqual(
            DayProgress.weekPosition(answers: answers, today: today, calendar: calendar),
            3,
            "Distinct this-week days: Mon, Tue, Thu"
        )
    }

    func testWeekPositionIsZeroOnFirstDay() {
        let today = date(2026, 1, 9)
        XCTAssertEqual(
            DayProgress.weekPosition(answers: [], today: today, calendar: calendar),
            0
        )
    }

    // MARK: - count phrase

    func testCountInWords() {
        XCTAssertEqual(TodayFilter.countPhrase(0), "Nothing")
        XCTAssertEqual(TodayFilter.countPhrase(1), "One thing")
        XCTAssertEqual(TodayFilter.countPhrase(2), "Two things")
        XCTAssertEqual(TodayFilter.countPhrase(7), "Seven things")
        XCTAssertEqual(TodayFilter.countPhrase(11), "11 things")
    }
}
