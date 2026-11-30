import XCTest
@testable import YouPlus

@MainActor
final class ReminderPlannerTests: XCTestCase {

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
        name: String = "x",
        schedule: Schedule,
        createdAt: Date,
        pausedAt: Date? = nil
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
            sortOrder: 0
        )
    }

    // Nov 29 2026 = Sunday. Used as the "today" anchor throughout.

    // MARK: - which days get a notification

    func testDailyHabitProducesEveryDayInWindow() {
        let h = habit(schedule: .daily, createdAt: date(2026, 1, 1))
        let days = ReminderPlanner.daysWithAnyHabitDue(
            [h], from: date(2026, 11, 29), days: 14, calendar: calendar
        )
        XCTAssertEqual(days.count, 14)
        XCTAssertEqual(days.first, date(2026, 11, 29))
        XCTAssertEqual(days.last, date(2026, 12, 12))
    }

    func testWeekdaysHabitSkipsWeekends() {
        let h = habit(schedule: .weekdays, createdAt: date(2026, 1, 1))
        let days = ReminderPlanner.daysWithAnyHabitDue(
            [h], from: date(2026, 11, 29), days: 14, calendar: calendar
        )
        // Nov 29 Sun (skip), Nov 30 Mon…Dec 4 Fri (5), Dec 5-6 weekend (skip),
        // Dec 7 Mon…Dec 11 Fri (5), Dec 12 Sat (skip) → 10 weekdays.
        XCTAssertEqual(days.count, 10)
        XCTAssertFalse(days.contains(date(2026, 11, 29))) // Sunday
        XCTAssertTrue(days.contains(date(2026, 11, 30)))  // Monday
        XCTAssertTrue(days.contains(date(2026, 12, 4)))   // Friday
        XCTAssertFalse(days.contains(date(2026, 12, 5)))  // Saturday
        XCTAssertFalse(days.contains(date(2026, 12, 6)))  // Sunday
    }

    func testPausedHabitContributesNothing() {
        let h = habit(
            schedule: .daily,
            createdAt: date(2026, 1, 1),
            pausedAt: date(2026, 11, 1)
        )
        let days = ReminderPlanner.daysWithAnyHabitDue(
            [h], from: date(2026, 11, 29), days: 14, calendar: calendar
        )
        XCTAssertTrue(days.isEmpty, "A paused habit never shows up on any day")
    }

    func testHabitCreatedPartwayThroughWindow() {
        let h = habit(schedule: .daily, createdAt: date(2026, 12, 5))
        let days = ReminderPlanner.daysWithAnyHabitDue(
            [h], from: date(2026, 11, 29), days: 14, calendar: calendar
        )
        // Dec 5 … Dec 12 = 8 days.
        XCTAssertEqual(days.count, 8)
        XCTAssertFalse(days.contains(date(2026, 12, 4)))
        XCTAssertTrue(days.contains(date(2026, 12, 5)))
    }

    func testUnionAcrossHabitsDoesNotDoubleCount() {
        let weekdays = habit(name: "wd", schedule: .weekdays, createdAt: date(2026, 1, 1))
        let saturdays = habit(name: "sat", schedule: .weekly([.saturday]), createdAt: date(2026, 1, 1))
        let days = ReminderPlanner.daysWithAnyHabitDue(
            [weekdays, saturdays], from: date(2026, 11, 29), days: 14, calendar: calendar
        )
        // 10 weekdays + 2 Saturdays (Dec 5, Dec 12) = 12. Sundays still skipped.
        XCTAssertEqual(days.count, 12)
        XCTAssertFalse(days.contains(date(2026, 11, 29)))
        XCTAssertTrue(days.contains(date(2026, 12, 5)))
        XCTAssertTrue(days.contains(date(2026, 12, 12)))
    }

    func testNoHabitsGivesEmpty() {
        let days = ReminderPlanner.daysWithAnyHabitDue(
            [], from: date(2026, 11, 29), days: 14, calendar: calendar
        )
        XCTAssertTrue(days.isEmpty)
    }

    func testCustomWindowLength() {
        let h = habit(schedule: .daily, createdAt: date(2026, 1, 1))
        let days = ReminderPlanner.daysWithAnyHabitDue(
            [h], from: date(2026, 11, 29), days: 3, calendar: calendar
        )
        XCTAssertEqual(days, [date(2026, 11, 29), date(2026, 11, 30), date(2026, 12, 1)])
    }

    // MARK: - count in the text

    func testNotificationBodySingular() {
        XCTAssertEqual(ReminderPlanner.notificationBody(dueCount: 1), "1 quick card for today.")
    }

    func testNotificationBodyPlural() {
        XCTAssertEqual(ReminderPlanner.notificationBody(dueCount: 2), "2 quick cards for today.")
        XCTAssertEqual(ReminderPlanner.notificationBody(dueCount: 7), "7 quick cards for today.")
    }

    // MARK: - due count on a specific day

    func testDueCountOnDay() {
        let today = date(2026, 11, 30) // Monday
        let daily    = habit(name: "daily",    schedule: .daily,              createdAt: date(2026, 1, 1))
        let weekdays = habit(name: "weekdays", schedule: .weekdays,           createdAt: date(2026, 1, 1))
        let fridays  = habit(name: "fridays",  schedule: .weekly([.friday]),  createdAt: date(2026, 1, 1))
        XCTAssertEqual(
            ReminderPlanner.dueCount(on: today, habits: [daily, weekdays, fridays], calendar: calendar),
            2,
            "Daily + weekdays fire on Monday, Fridays does not"
        )
    }

    func testDueCountExcludesPaused() {
        let today = date(2026, 11, 30)
        let active = habit(name: "active", schedule: .daily, createdAt: date(2026, 1, 1))
        let paused = habit(name: "paused", schedule: .daily,
                           createdAt: date(2026, 1, 1), pausedAt: date(2026, 11, 1))
        XCTAssertEqual(
            ReminderPlanner.dueCount(on: today, habits: [active, paused], calendar: calendar),
            1
        )
    }
}
