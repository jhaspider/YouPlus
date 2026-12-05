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
        asksAbout: AsksAbout = .sameDay,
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
            asksAbout: asksAbout,
            pausedAt: pausedAt,
            sortOrder: sortOrder
        )
    }

    // MARK: - order within sameDay group

    func testSameDayCardsOrderedBySortOrder() {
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
        XCTAssertEqual(
            cards.map(\.habit.name),
            ["Fri thing", "Walk", "Sleep", "Weekdays"]
        )
        XCTAssertTrue(cards.allSatisfy { !$0.aboutLastNight })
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
        XCTAssertEqual(cards.map(\.habit.name), ["Walk", "Sleep"])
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
        XCTAssertEqual(cards.map(\.habit.name), ["Walk"])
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
        XCTAssertEqual(cards.map(\.habit.name), ["Walk"])
    }

    // MARK: - previous-day cards (SPEC §3 "Tonight's cards")

    func testPreviousDayCardsAppearFirstMarkedAboutLastNight() {
        // Tonight = Fri 9 Jan 2026. Yesterday = Thu 8 Jan.
        let today = date(2026, 1, 9)
        let yesterday = date(2026, 1, 8)

        let sleep = habit(
            name: "Sleep by 11:30", schedule: .daily,
            createdAt: date(2026, 1, 1), asksAbout: .previousDay, sortOrder: 5
        )
        let walk = habit(
            name: "Walk", schedule: .daily,
            createdAt: date(2026, 1, 1), asksAbout: .sameDay, sortOrder: 0
        )
        let read = habit(
            name: "Read", schedule: .daily,
            createdAt: date(2026, 1, 1), asksAbout: .sameDay, sortOrder: 1
        )

        let cards = TonightPlan.cards(
            habits: [walk, read, sleep], answers: [],
            today: today, calendar: calendar
        )
        XCTAssertEqual(
            cards.map(\.habit.name),
            ["Sleep by 11:30", "Walk", "Read"]
        )
        XCTAssertTrue(cards.first?.aboutLastNight == true)
        XCTAssertEqual(cards.first?.day, yesterday)
        XCTAssertTrue(cards.dropFirst().allSatisfy { !$0.aboutLastNight })
        XCTAssertTrue(cards.dropFirst().allSatisfy { $0.day == today })
    }

    func testPreviousDayCardSavesAnswerForYesterday() {
        let today = date(2026, 1, 9)
        let yesterday = date(2026, 1, 8)
        let sleep = habit(
            name: "Sleep", schedule: .daily,
            createdAt: date(2026, 1, 1), asksAbout: .previousDay, sortOrder: 0
        )
        let cards = TonightPlan.cards(
            habits: [sleep], answers: [], today: today, calendar: calendar
        )
        XCTAssertEqual(cards.count, 1)
        XCTAssertEqual(cards[0].day, yesterday)
    }

    func testPreviousDayCardSkippedWhenAnswerExistsForYesterday() {
        let today = date(2026, 1, 9)
        let yesterday = date(2026, 1, 8)
        let sleep = habit(
            name: "Sleep", schedule: .daily,
            createdAt: date(2026, 1, 1), asksAbout: .previousDay, sortOrder: 0
        )
        let answers = [
            Answer(habitId: sleep.id, day: yesterday, value: .did)
        ]
        let cards = TonightPlan.cards(
            habits: [sleep], answers: answers, today: today, calendar: calendar
        )
        XCTAssertTrue(cards.isEmpty)
    }

    func testPreviousDayCardNotShownWhenHabitWasNotDueYesterday() {
        // Weekly habit set to Fri only, with previousDay.
        // Tonight = Sat 10 Jan 2026 → yesterday = Fri 9 Jan: due.
        // Tonight = Fri 9 Jan 2026 → yesterday = Thu 8 Jan: NOT due.
        let weeklyFri = habit(
            name: "Weekly Fri", schedule: .weekly([.friday]),
            createdAt: date(2026, 1, 1),
            asksAbout: .previousDay, sortOrder: 0
        )
        let fri = TonightPlan.cards(
            habits: [weeklyFri], answers: [], today: date(2026, 1, 9), calendar: calendar
        )
        let sat = TonightPlan.cards(
            habits: [weeklyFri], answers: [], today: date(2026, 1, 10), calendar: calendar
        )
        XCTAssertTrue(fri.isEmpty)
        XCTAssertEqual(sat.count, 1)
        XCTAssertTrue(sat[0].aboutLastNight)
    }

    func testMixedOrderPreviousDayGroupFirstEachGroupBySortOrder() {
        let today = date(2026, 1, 9)
        // previousDay habits (expected first, sorted by sortOrder):
        let prevA = habit(
            name: "PrevA", schedule: .daily, createdAt: date(2026, 1, 1),
            asksAbout: .previousDay, sortOrder: 3
        )
        let prevB = habit(
            name: "PrevB", schedule: .daily, createdAt: date(2026, 1, 1),
            asksAbout: .previousDay, sortOrder: 1
        )
        // sameDay (expected second):
        let sameA = habit(
            name: "SameA", schedule: .daily, createdAt: date(2026, 1, 1),
            asksAbout: .sameDay, sortOrder: 2
        )
        let sameB = habit(
            name: "SameB", schedule: .daily, createdAt: date(2026, 1, 1),
            asksAbout: .sameDay, sortOrder: 4
        )

        let cards = TonightPlan.cards(
            habits: [sameB, prevA, sameA, prevB], answers: [],
            today: today, calendar: calendar
        )
        XCTAssertEqual(cards.map(\.habit.name), ["PrevB", "PrevA", "SameA", "SameB"])
    }
}
