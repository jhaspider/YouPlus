import XCTest
@testable import YouPlus

@MainActor
final class ProjectionTests: XCTestCase {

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
        name: String = "Walk",
        schedule: Schedule = .daily,
        createdAt: Date,
        sortOrder: Int = 0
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
            pausedAt: nil,
            sortOrder: sortOrder
        )
    }

    private func answer(_ habit: Habit, _ day: Date, _ value: AnswerValue) -> Answer {
        Answer(habitId: habit.id, day: calendar.startOfDay(for: day), value: value)
    }

    // MARK: - automatic flag

    func testHabitIsAutomaticAfter30OutOf40Dids() {
        // Daily habit, 50 days old. 32 Did in the last 40 days.
        let today = date(2026, 4, 30)
        let h = habit(createdAt: date(2026, 1, 1))
        var answers: [Answer] = []
        for offset in 0..<40 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            answers.append(answer(h, day, offset < 32 ? .did : .missed))
        }
        let fit = Projection.summary(
            habits: [h], answers: answers, today: today, calendar: calendar
        ).fits.first!
        XCTAssertTrue(fit.isAutomatic)
        XCTAssertNil(fit.automaticBy, "Already automatic — no projection date")
    }

    func testHabitNotYetAutomaticWithOnly29Dids() {
        // Exactly one Did below threshold.
        let today = date(2026, 4, 30)
        let h = habit(createdAt: date(2026, 1, 1))
        var answers: [Answer] = []
        for offset in 0..<40 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            answers.append(answer(h, day, offset < 29 ? .did : .missed))
        }
        let fit = Projection.summary(
            habits: [h], answers: answers, today: today, calendar: calendar
        ).fits.first!
        XCTAssertFalse(fit.isAutomatic)
    }

    // MARK: - projection date

    func testLowRateHabitHasNoAutomaticDate() {
        // 5/14 = 36% — below the 75% needed to ever cross 30/40.
        let today = date(2026, 4, 30)
        let h = habit(createdAt: date(2026, 1, 1))
        var answers: [Answer] = []
        for offset in 0..<14 {
            answers.append(answer(h,
                calendar.date(byAdding: .day, value: -offset, to: today)!,
                offset < 5 ? .did : .missed))
        }
        let fit = Projection.summary(
            habits: [h], answers: answers, today: today, calendar: calendar
        ).fits.first!
        XCTAssertFalse(fit.isAutomatic)
        XCTAssertNil(fit.automaticBy, "Rate below 75% can never reach 30/40")
    }

    func testHighRateGivesFutureAutomaticDate() {
        // 13/14 recent + only 22/40 in long window → below threshold now but
        // growing fast → should project a future date.
        let today = date(2026, 4, 30)
        let h = habit(createdAt: date(2026, 1, 1))
        var answers: [Answer] = []
        for offset in 0..<40 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let did: Bool
            if offset < 14 {
                did = offset != 7  // 13/14 recent
            } else {
                did = offset % 4 == 0  // Older: sparse Dids
            }
            answers.append(answer(h, day, did ? .did : .missed))
        }
        let fit = Projection.summary(
            habits: [h], answers: answers, today: today, calendar: calendar
        ).fits.first!
        XCTAssertFalse(fit.isAutomatic)
        XCTAssertNotNil(fit.automaticBy, "High rate should project a date")
        XCTAssertGreaterThan(fit.automaticBy!, today)
    }

    // MARK: - side quest flag

    func testSideQuestWhenUnder45Percent() {
        // 5/14 = 36% → side quest.
        let today = date(2026, 4, 30)
        let h = habit(createdAt: date(2026, 1, 1))
        var answers: [Answer] = []
        for offset in 0..<14 {
            answers.append(answer(h,
                calendar.date(byAdding: .day, value: -offset, to: today)!,
                offset < 5 ? .did : .missed))
        }
        let fit = Projection.summary(
            habits: [h], answers: answers, today: today, calendar: calendar
        ).fits.first!
        XCTAssertTrue(fit.isSideQuest)
    }

    func testNotSideQuestAt45Percent() {
        // 7/14 = 50% → not a side quest.
        let today = date(2026, 4, 30)
        let h = habit(createdAt: date(2026, 1, 1))
        var answers: [Answer] = []
        for offset in 0..<14 {
            answers.append(answer(h,
                calendar.date(byAdding: .day, value: -offset, to: today)!,
                offset < 7 ? .did : .missed))
        }
        let fit = Projection.summary(
            habits: [h], answers: answers, today: today, calendar: calendar
        ).fits.first!
        XCTAssertFalse(fit.isSideQuest)
    }

    // MARK: - plain line

    func testPlainLineReferencesBestAndWeakest() {
        let today = date(2026, 4, 30)
        let walk = habit(name: "Walk", createdAt: date(2026, 1, 1), sortOrder: 0)
        let water = habit(name: "Drink water", createdAt: date(2026, 1, 1), sortOrder: 1)
        var answers: [Answer] = []
        // Walk 14/14 Did; Water 2/14 Did.
        for offset in 0..<14 {
            let day = calendar.date(byAdding: .day, value: -offset, to: today)!
            answers.append(answer(walk, day, .did))
            answers.append(answer(water, day, offset < 2 ? .did : .missed))
        }
        let summary = Projection.summary(
            habits: [walk, water], answers: answers, today: today, calendar: calendar
        )
        let line = Projection.plainLine(summary: summary, calendar: calendar)

        XCTAssertTrue(line.contains("Walk"), "Best habit should appear: \(line)")
        XCTAssertTrue(line.contains("Drink water"), "Weakest habit should appear: \(line)")
        XCTAssertTrue(line.contains("At this pace"), "Line should open per SPEC: \(line)")
    }

    func testPlainLineQuietWhenNoData() {
        let today = date(2026, 4, 30)
        let walk = habit(createdAt: date(2026, 4, 30))  // Created today, no history.
        let summary = Projection.summary(
            habits: [walk], answers: [], today: today, calendar: calendar
        )
        let line = Projection.plainLine(summary: summary, calendar: calendar)
        XCTAssertFalse(line.isEmpty)
    }

    // MARK: - end-of-next-month helper (via plainLine)

    func testPlainLineUsesEndOfNextMonth() {
        // today = 2026-04-30 → end of next month = 2026-05-31.
        let today = date(2026, 4, 15)
        let walk = habit(createdAt: date(2026, 1, 1))
        var answers: [Answer] = []
        for offset in 0..<14 {
            answers.append(answer(walk,
                calendar.date(byAdding: .day, value: -offset, to: today)!,
                .did))
        }
        let summary = Projection.summary(
            habits: [walk], answers: answers, today: today, calendar: calendar
        )
        let line = Projection.plainLine(summary: summary, calendar: calendar)
        XCTAssertTrue(
            line.contains("31 May"),
            "Plain line should carry end-of-next-month date: \(line)"
        )
    }
}
