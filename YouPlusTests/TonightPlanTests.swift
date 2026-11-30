import XCTest
@testable import YouPlus

@MainActor
final class TonightPlanTests: XCTestCase {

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

    // MARK: - order

    func testCardOrderIsDailyFirstThenSortOrder() {
        let today = date(2026, 1, 9) // Friday
        let items = [
            habit(name: "Fri thing", schedule: .weekly([.friday]), createdAt: date(2026, 1, 1), sortOrder: 0),
            habit(name: "Walk",      schedule: .daily,             createdAt: date(2026, 1, 1), sortOrder: 1),
            habit(name: "Sleep",     schedule: .daily,             createdAt: date(2026, 1, 1), sortOrder: 2),
            habit(name: "Weekdays",  schedule: .weekdays,          createdAt: date(2026, 1, 1), sortOrder: 3)
        ]

        let cards = TonightPlan.cards(
            habits: items, answers: [], today: today, calendar: calendar
        )
        XCTAssertEqual(cards.map(\.name), ["Walk", "Sleep", "Fri thing", "Weekdays"])
    }

    // MARK: - skipping answered habits

    func testHabitsAnsweredTodayAreSkipped() {
        let today = date(2026, 1, 9)
        let walk = habit(name: "Walk", schedule: .daily, createdAt: date(2026, 1, 1), sortOrder: 0)
        let read = habit(name: "Read", schedule: .daily, createdAt: date(2026, 1, 1), sortOrder: 1)
        let sleep = habit(name: "Sleep", schedule: .daily, createdAt: date(2026, 1, 1), sortOrder: 2)

        let answers = [
            Answer(habitId: read.id, day: today, value: .did)
        ]
        let cards = TonightPlan.cards(
            habits: [walk, read, sleep], answers: answers, today: today, calendar: calendar
        )
        XCTAssertEqual(cards.map(\.name), ["Walk", "Sleep"])
    }

    func testAnswersFromOtherDaysDoNotSkip() {
        let today = date(2026, 1, 9)
        let walk = habit(name: "Walk", schedule: .daily, createdAt: date(2026, 1, 1), sortOrder: 0)
        let answers = [
            Answer(habitId: walk.id, day: date(2026, 1, 8), value: .did),
            Answer(habitId: walk.id, day: date(2026, 1, 7), value: .missed)
        ]
        let cards = TonightPlan.cards(
            habits: [walk], answers: answers, today: today, calendar: calendar
        )
        XCTAssertEqual(cards.map(\.name), ["Walk"])
    }

    func testEmptyWhenEverythingAnswered() {
        let today = date(2026, 1, 9)
        let walk = habit(name: "Walk", schedule: .daily, createdAt: date(2026, 1, 1), sortOrder: 0)
        let read = habit(name: "Read", schedule: .daily, createdAt: date(2026, 1, 1), sortOrder: 1)
        let answers = [
            Answer(habitId: walk.id, day: today, value: .did),
            Answer(habitId: read.id, day: today, value: .missed)
        ]
        let cards = TonightPlan.cards(
            habits: [walk, read], answers: answers, today: today, calendar: calendar
        )
        XCTAssertTrue(cards.isEmpty)
    }

    func testPausedHabitsAreNotCards() {
        let today = date(2026, 1, 9)
        let walk = habit(name: "Walk", schedule: .daily, createdAt: date(2026, 1, 1), sortOrder: 0)
        let paused = habit(
            name: "Meditate", schedule: .daily,
            createdAt: date(2026, 1, 1), pausedAt: date(2026, 1, 5), sortOrder: 1
        )
        let cards = TonightPlan.cards(
            habits: [walk, paused], answers: [], today: today, calendar: calendar
        )
        XCTAssertEqual(cards.map(\.name), ["Walk"])
    }
}
