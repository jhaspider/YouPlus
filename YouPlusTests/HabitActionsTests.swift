import XCTest
import SwiftData
@testable import YouPlus

@MainActor
final class HabitActionsTests: XCTestCase {

    private func makeContext() throws -> ModelContext {
        let container = try ModelContainer(
            for: Habit.self, Answer.self, AppSettings.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return ModelContext(container)
    }

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal.date(from: DateComponents(year: y, month: m, day: d))!
    }

    // MARK: - editing a schedule doesn't change past answers

    func testEditingScheduleLeavesPastAnswersIntact() throws {
        let context = try makeContext()
        let habit = Habit(
            name: "Read",
            icon: "book",
            color: .amber,
            benefit: nil,
            question: "?",
            schedule: .daily,
            time: nil,
            createdAt: date(2026, 1, 1),
            pausedAt: nil,
            sortOrder: 0
        )
        context.insert(habit)
        let past = [
            Answer(habitId: habit.id, day: date(2026, 1, 5), value: .did,
                   answeredAt: date(2026, 1, 5), editedAt: nil),
            Answer(habitId: habit.id, day: date(2026, 1, 6), value: .missed,
                   answeredAt: date(2026, 1, 6), editedAt: nil)
        ]
        for a in past { context.insert(a) }
        try context.save()

        // Edit the schedule — e.g. from daily to Fridays-only.
        habit.schedule = .weekly([.friday])
        habit.name = "Read 20 minutes"
        try context.save()

        let fetched = try context.fetch(
            FetchDescriptor<Answer>(sortBy: [SortDescriptor(\.day)])
        )
        XCTAssertEqual(fetched.count, 2)
        XCTAssertEqual(fetched[0].day, date(2026, 1, 5))
        XCTAssertEqual(fetched[0].value, .did)
        XCTAssertNil(fetched[0].editedAt)
        XCTAssertEqual(fetched[1].day, date(2026, 1, 6))
        XCTAssertEqual(fetched[1].value, .missed)
        XCTAssertNil(fetched[1].editedAt)
    }

    // MARK: - deleting removes the answers too

    func testDeletingHabitRemovesItsAnswers() throws {
        let context = try makeContext()

        let keep = Habit(
            name: "Keep",
            icon: "star",
            color: .teal,
            benefit: nil,
            question: "?",
            schedule: .daily,
            time: nil,
            createdAt: date(2026, 1, 1),
            pausedAt: nil,
            sortOrder: 0
        )
        let drop = Habit(
            name: "Drop",
            icon: "star",
            color: .rose,
            benefit: nil,
            question: "?",
            schedule: .daily,
            time: nil,
            createdAt: date(2026, 1, 1),
            pausedAt: nil,
            sortOrder: 1
        )
        context.insert(keep)
        context.insert(drop)
        context.insert(Answer(habitId: keep.id, day: date(2026, 1, 5), value: .did))
        context.insert(Answer(habitId: drop.id, day: date(2026, 1, 5), value: .did))
        context.insert(Answer(habitId: drop.id, day: date(2026, 1, 6), value: .missed))
        context.insert(Answer(habitId: drop.id, day: date(2026, 1, 7), value: .did))
        try context.save()

        try HabitActions.delete(drop, in: context)

        let habits = try context.fetch(FetchDescriptor<Habit>())
        XCTAssertEqual(habits.count, 1)
        XCTAssertEqual(habits.first?.name, "Keep")

        let answers = try context.fetch(FetchDescriptor<Answer>())
        XCTAssertEqual(answers.count, 1, "Only the kept habit's answer should remain")
        XCTAssertEqual(answers.first?.habitId, keep.id)
    }

    // MARK: - a paused habit is never due

    func testPausedHabitIsNeverDue() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        cal.firstWeekday = 2

        let habit = Habit(
            name: "Meditate",
            icon: "figure.mind.and.body",
            color: .indigo,
            benefit: nil,
            question: "?",
            schedule: .daily,
            time: nil,
            createdAt: date(2026, 1, 1),
            pausedAt: nil,
            sortOrder: 0
        )

        // Before pausing, a mid-range day is due.
        XCTAssertTrue(ScheduleRules.isDue(habit, on: date(2026, 6, 15), calendar: cal))

        // Pause at a moment, then assert no day on or after the pause is due.
        habit.pausedAt = date(2026, 6, 10)
        for offset in 0..<60 {
            let day = cal.date(byAdding: .day, value: offset, to: date(2026, 6, 10))!
            XCTAssertFalse(
                ScheduleRules.isDue(habit, on: day, calendar: cal),
                "Paused habit should not be due on \(day)"
            )
        }
        // Days before the pause are still due.
        XCTAssertTrue(ScheduleRules.isDue(habit, on: date(2026, 6, 9), calendar: cal))
    }
}
