#if DEBUG
import XCTest
import SwiftData
@testable import YouPlus

@MainActor
final class DevToolsTests: XCTestCase {

    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d))!
    }

    private func container() throws -> ModelContainer {
        try ModelContainer(
            for: Habit.self, Answer.self, AppSettings.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    // MARK: - deleteLastCheckIn

    func testDeleteLastCheckInRemovesOnlyMostRecentDay() throws {
        let c = try container()
        let ctx = c.mainContext
        let h1 = UUID(), h2 = UUID()

        // Day A (older): two answers
        ctx.insert(Answer(habitId: h1, day: date(2026, 1, 10), value: .did))
        ctx.insert(Answer(habitId: h2, day: date(2026, 1, 10), value: .missed))
        // Day B (most recent): three answers — these should be deleted
        ctx.insert(Answer(habitId: h1, day: date(2026, 1, 12), value: .did))
        ctx.insert(Answer(habitId: h2, day: date(2026, 1, 12), value: .did))
        ctx.insert(Answer(habitId: h1, day: date(2026, 1, 12), value: .missed))
        try ctx.save()

        let result = DevTools.deleteLastCheckIn(context: ctx, calendar: calendar)
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(result.day, date(2026, 1, 12))

        let remaining = try ctx.fetch(FetchDescriptor<Answer>())
        XCTAssertEqual(remaining.count, 2)
        XCTAssertTrue(remaining.allSatisfy { calendar.startOfDay(for: $0.day) == date(2026, 1, 10) })
    }

    func testDeleteLastCheckInWithEmptyStoreIsNoOp() throws {
        let c = try container()
        let ctx = c.mainContext
        let result = DevTools.deleteLastCheckIn(context: ctx, calendar: calendar)
        XCTAssertEqual(result.count, 0)
        XCTAssertNil(result.day)
    }

    func testDeleteLastCheckInLeavesHabitsAndSettings() throws {
        let c = try container()
        let ctx = c.mainContext
        let habit = Habit(
            name: "Walk", icon: "figure.walk", color: .teal,
            benefit: nil, question: "?", schedule: .daily, time: nil,
            createdAt: date(2026, 1, 1), pausedAt: nil, sortOrder: 0
        )
        ctx.insert(habit)
        ctx.insert(AppSettings())
        ctx.insert(Answer(habitId: habit.id, day: date(2026, 1, 10), value: .did))
        try ctx.save()

        _ = DevTools.deleteLastCheckIn(context: ctx, calendar: calendar)

        XCTAssertEqual(try ctx.fetch(FetchDescriptor<Habit>()).count, 1)
        XCTAssertEqual(try ctx.fetch(FetchDescriptor<AppSettings>()).count, 1)
        XCTAssertEqual(try ctx.fetch(FetchDescriptor<Answer>()).count, 0)
    }

    // MARK: - deleteAllCheckIns

    func testDeleteAllCheckInsRemovesEveryAnswer() throws {
        let c = try container()
        let ctx = c.mainContext
        let h1 = UUID(), h2 = UUID()
        ctx.insert(Answer(habitId: h1, day: date(2026, 1, 10), value: .did))
        ctx.insert(Answer(habitId: h2, day: date(2026, 1, 11), value: .missed))
        ctx.insert(Answer(habitId: h1, day: date(2026, 1, 12), value: .did))
        try ctx.save()

        let n = DevTools.deleteAllCheckIns(context: ctx)
        XCTAssertEqual(n, 3)
        XCTAssertEqual(try ctx.fetch(FetchDescriptor<Answer>()).count, 0)
    }

    func testDeleteAllCheckInsWithEmptyStoreIsNoOp() throws {
        let c = try container()
        let ctx = c.mainContext
        XCTAssertEqual(DevTools.deleteAllCheckIns(context: ctx), 0)
    }

    func testDeleteAllCheckInsLeavesHabitsAndSettings() throws {
        let c = try container()
        let ctx = c.mainContext
        let habit = Habit(
            name: "Walk", icon: "figure.walk", color: .teal,
            benefit: nil, question: "?", schedule: .daily, time: nil,
            createdAt: date(2026, 1, 1), pausedAt: nil, sortOrder: 0
        )
        ctx.insert(habit)
        ctx.insert(AppSettings())
        ctx.insert(Answer(habitId: habit.id, day: date(2026, 1, 10), value: .did))
        ctx.insert(Answer(habitId: habit.id, day: date(2026, 1, 11), value: .missed))
        try ctx.save()

        _ = DevTools.deleteAllCheckIns(context: ctx)

        XCTAssertEqual(try ctx.fetch(FetchDescriptor<Habit>()).count, 1)
        XCTAssertEqual(try ctx.fetch(FetchDescriptor<AppSettings>()).count, 1)
        XCTAssertEqual(try ctx.fetch(FetchDescriptor<Answer>()).count, 0)
    }
}
#endif
