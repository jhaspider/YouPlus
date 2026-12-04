import XCTest
import SwiftData
@testable import YouPlus

final class ExportTests: XCTestCase {

    private func date(_ y: Int, _ m: Int, _ d: Int, _ hh: Int = 0, _ mm: Int = 0) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal.date(from: DateComponents(year: y, month: m, day: d, hour: hh, minute: mm))!
    }

    private func sampleHabits() -> [Habit] {
        [
            Habit(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
                name: "Walk",
                icon: "figure.walk",
                color: .teal,
                benefit: "Lifts your mood and energy",
                question: "Did you get out and move?",
                schedule: .daily,
                time: nil,
                createdAt: date(2026, 1, 10),
                pausedAt: nil,
                sortOrder: 0
            ),
            Habit(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
                name: "Read 20 minutes",
                icon: "book",
                color: .amber,
                benefit: "A quieter mind before bed",
                question: "A book, not a feed?",
                schedule: .weekdays,
                time: 20 * 60,
                createdAt: date(2026, 2, 1),
                pausedAt: nil,
                sortOrder: 1
            ),
            Habit(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000003")!,
                name: "Call family",
                icon: "phone",
                color: .amber,
                benefit: nil,
                question: "Did you call them?",
                schedule: .weekly([.friday]),
                time: nil,
                createdAt: date(2026, 3, 1),
                pausedAt: date(2026, 5, 1),
                sortOrder: 2
            ),
            Habit(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000004")!,
                name: "Review spending",
                icon: "creditcard",
                color: .olive,
                benefit: "No surprises at month end",
                question: "Looked at the month?",
                schedule: .monthly(1),
                time: nil,
                createdAt: date(2026, 1, 1),
                pausedAt: nil,
                sortOrder: 3
            ),
            Habit(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000005")!,
                name: "Every 3 days",
                icon: "drop",
                color: .blue,
                benefit: nil,
                question: "?",
                schedule: .everyNDays(3),
                time: nil,
                createdAt: date(2026, 1, 15),
                pausedAt: nil,
                sortOrder: 4
            )
        ]
    }

    private func sampleAnswers(for habits: [Habit]) -> [Answer] {
        [
            Answer(
                habitId: habits[0].id,
                day: date(2026, 11, 20),
                value: .did,
                answeredAt: date(2026, 11, 20, 21, 35),
                editedAt: nil
            ),
            Answer(
                habitId: habits[0].id,
                day: date(2026, 11, 21),
                value: .missed,
                answeredAt: date(2026, 11, 21, 21, 40),
                editedAt: date(2026, 11, 22, 8, 15)
            ),
            Answer(
                habitId: habits[1].id,
                day: date(2026, 11, 20),
                value: .did,
                answeredAt: date(2026, 11, 20, 21, 36),
                editedAt: nil
            )
        ]
    }

    private func sampleSettings() -> AppSettings {
        AppSettings(
            checkInTime: 21 * 60 + 30,
            appearance: .auto,
            lastExportedAt: date(2026, 11, 22, 9, 5)
        )
    }

    // MARK: - round trip

    func testRoundTripPreservesHabits() throws {
        let habits = sampleHabits()
        let doc = Export.makeDocument(
            habits: habits,
            answers: [],
            settings: sampleSettings(),
            exportedAt: date(2026, 11, 29)
        )
        let data = try Export.encode(doc)
        let decoded = try Export.decode(data)

        XCTAssertEqual(decoded.habits.count, habits.count)
        for (expected, actual) in zip(habits, decoded.habits) {
            XCTAssertEqual(actual.id, expected.id)
            XCTAssertEqual(actual.name, expected.name)
            XCTAssertEqual(actual.icon, expected.icon)
            XCTAssertEqual(actual.color, expected.color)
            XCTAssertEqual(actual.benefit, expected.benefit)
            XCTAssertEqual(actual.question, expected.question)
            XCTAssertEqual(actual.schedule, expected.schedule)
            XCTAssertEqual(actual.time, expected.time)
            XCTAssertEqual(actual.createdAt, expected.createdAt)
            XCTAssertEqual(actual.pausedAt, expected.pausedAt)
            XCTAssertEqual(actual.sortOrder, expected.sortOrder)
        }
    }

    func testRoundTripPreservesAnswers() throws {
        let habits = sampleHabits()
        let answers = sampleAnswers(for: habits)
        let doc = Export.makeDocument(
            habits: habits,
            answers: answers,
            settings: sampleSettings(),
            exportedAt: date(2026, 11, 29)
        )
        let data = try Export.encode(doc)
        let decoded = try Export.decode(data)

        XCTAssertEqual(decoded.answers.count, answers.count)
        for (expected, actual) in zip(answers, decoded.answers) {
            XCTAssertEqual(actual.habitId, expected.habitId)
            XCTAssertEqual(actual.day, expected.day)
            XCTAssertEqual(actual.value, expected.value)
            XCTAssertEqual(actual.answeredAt, expected.answeredAt)
            XCTAssertEqual(actual.editedAt, expected.editedAt)
        }
    }

    func testRoundTripPreservesSettings() throws {
        let settings = sampleSettings()
        let doc = Export.makeDocument(
            habits: [],
            answers: [],
            settings: settings,
            exportedAt: date(2026, 11, 29)
        )
        let data = try Export.encode(doc)
        let decoded = try Export.decode(data)

        XCTAssertEqual(decoded.settings.checkInTime, settings.checkInTime)
        XCTAssertEqual(decoded.settings.appearance, settings.appearance)
        XCTAssertEqual(decoded.settings.lastExportedAt, settings.lastExportedAt)
    }

    func testRoundTripThroughModelContext() throws {
        let container = try ModelContainer(
            for: Habit.self, Answer.self, AppSettings.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)

        let habits = sampleHabits()
        let answers = sampleAnswers(for: habits)
        let settings = sampleSettings()
        for h in habits { context.insert(h) }
        for a in answers { context.insert(a) }
        context.insert(settings)
        try context.save()

        let doc = Export.makeDocument(
            habits: habits,
            answers: answers,
            settings: settings,
            exportedAt: date(2026, 11, 29)
        )
        let data = try Export.encode(doc)

        // Reset: fresh container, apply import.
        let importContainer = try ModelContainer(
            for: Habit.self, Answer.self, AppSettings.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let importContext = ModelContext(importContainer)
        try Export.applyImport(data, into: importContext)

        let importedHabits = try importContext.fetch(
            FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.sortOrder)])
        )
        let importedAnswers = try importContext.fetch(
            FetchDescriptor<Answer>(sortBy: [SortDescriptor(\.answeredAt)])
        )
        let importedSettings = try importContext.fetch(FetchDescriptor<AppSettings>())

        XCTAssertEqual(importedHabits.count, habits.count)
        for (expected, actual) in zip(habits, importedHabits) {
            XCTAssertEqual(actual.id, expected.id)
            XCTAssertEqual(actual.name, expected.name)
            XCTAssertEqual(actual.color, expected.color)
            XCTAssertEqual(actual.schedule, expected.schedule)
            XCTAssertEqual(actual.createdAt, expected.createdAt)
            XCTAssertEqual(actual.pausedAt, expected.pausedAt)
        }
        XCTAssertEqual(importedAnswers.count, answers.count)
        XCTAssertEqual(importedSettings.count, 1)
        XCTAssertEqual(importedSettings.first?.checkInTime, settings.checkInTime)
        XCTAssertEqual(importedSettings.first?.appearance, settings.appearance)
        XCTAssertEqual(importedSettings.first?.lastExportedAt, settings.lastExportedAt)
    }

    // MARK: - import replaces

    func testApplyImportReplacesExistingData() throws {
        let container = try ModelContainer(
            for: Habit.self, Answer.self, AppSettings.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)

        // Pre-fill with unrelated data.
        let stale = Habit(
            name: "Stale",
            icon: "star",
            color: .rose,
            benefit: nil,
            question: "?",
            schedule: .daily,
            time: nil,
            createdAt: date(2025, 1, 1),
            pausedAt: nil,
            sortOrder: 999
        )
        context.insert(stale)
        context.insert(Answer(
            habitId: stale.id,
            day: date(2025, 1, 2),
            value: .did
        ))
        context.insert(AppSettings(checkInTime: 20 * 60, appearance: .light))
        try context.save()

        // Import a fresh document.
        let doc = Export.makeDocument(
            habits: sampleHabits(),
            answers: sampleAnswers(for: sampleHabits()),
            settings: sampleSettings(),
            exportedAt: date(2026, 11, 29)
        )
        let data = try Export.encode(doc)
        try Export.applyImport(data, into: context)

        let habits = try context.fetch(FetchDescriptor<Habit>())
        let answers = try context.fetch(FetchDescriptor<Answer>())
        let settings = try context.fetch(FetchDescriptor<AppSettings>())

        XCTAssertFalse(habits.contains { $0.name == "Stale" })
        XCTAssertEqual(habits.count, 5)
        XCTAssertEqual(answers.count, 3)
        XCTAssertEqual(settings.count, 1)
        XCTAssertEqual(settings.first?.appearance, .auto)
    }

    // MARK: - file name

    func testFileNameFormat() {
        let d = date(2026, 1, 9)
        XCTAssertEqual(Export.fileName(for: d), "youplus-export-2026-01-09.json")
    }

    // MARK: - broken file changes nothing

    private func fillContext(_ context: ModelContext) throws {
        let habits = sampleHabits()
        let answers = sampleAnswers(for: habits)
        for h in habits { context.insert(h) }
        for a in answers { context.insert(a) }
        context.insert(sampleSettings())
        try context.save()
    }

    private func snapshot(_ context: ModelContext) throws -> (habits: [Habit], answers: [Answer], settings: [AppSettings]) {
        let habits = try context.fetch(FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.sortOrder)]))
        let answers = try context.fetch(FetchDescriptor<Answer>(sortBy: [SortDescriptor(\.answeredAt)]))
        let settings = try context.fetch(FetchDescriptor<AppSettings>())
        return (habits, answers, settings)
    }

    func testBrokenJSONLeavesExistingDataUntouched() throws {
        let container = try ModelContainer(
            for: Habit.self, Answer.self, AppSettings.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        try fillContext(context)
        let before = try snapshot(context)

        let garbage = Data("not json at all {".utf8)
        XCTAssertThrowsError(try Export.applyImport(garbage, into: context))

        let after = try snapshot(context)
        XCTAssertEqual(after.habits.map(\.id), before.habits.map(\.id))
        XCTAssertEqual(after.answers.map(\.habitId), before.answers.map(\.habitId))
        XCTAssertEqual(after.answers.map(\.day), before.answers.map(\.day))
        XCTAssertEqual(after.settings.first?.checkInTime, before.settings.first?.checkInTime)
        XCTAssertEqual(after.settings.first?.appearance, before.settings.first?.appearance)
    }

    func testJSONMissingRequiredFieldsLeavesExistingDataUntouched() throws {
        let container = try ModelContainer(
            for: Habit.self, Answer.self, AppSettings.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        try fillContext(context)
        let before = try snapshot(context)

        // Valid JSON but wrong shape — missing version/habits/answers/settings.
        let wrongShape = Data(#"{ "hello": "world" }"#.utf8)
        XCTAssertThrowsError(try Export.applyImport(wrongShape, into: context))

        let after = try snapshot(context)
        XCTAssertEqual(after.habits.count, before.habits.count)
        XCTAssertEqual(after.answers.count, before.answers.count)
        XCTAssertEqual(after.settings.count, before.settings.count)
    }

    // MARK: - paused habits and edited answers round trip

    func testPausedHabitSurvivesRoundTrip() throws {
        let habits = sampleHabits()
        let pausedSource = habits.first { $0.pausedAt != nil }
        XCTAssertNotNil(pausedSource, "sample should include a paused habit")

        let doc = Export.makeDocument(
            habits: habits,
            answers: [],
            settings: sampleSettings(),
            exportedAt: date(2026, 11, 29)
        )
        let data = try Export.encode(doc)

        let container = try ModelContainer(
            for: Habit.self, Answer.self, AppSettings.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        try Export.applyImport(data, into: context)

        let imported = try context.fetch(FetchDescriptor<Habit>())
        let pausedImported = imported.first { $0.id == pausedSource?.id }
        XCTAssertNotNil(pausedImported)
        XCTAssertEqual(pausedImported?.pausedAt, pausedSource?.pausedAt)
    }

    func testEditedAnswerSurvivesRoundTrip() throws {
        let habits = sampleHabits()
        let answers = sampleAnswers(for: habits)
        let editedSource = answers.first { $0.editedAt != nil }
        XCTAssertNotNil(editedSource, "sample should include an edited answer")

        let doc = Export.makeDocument(
            habits: habits,
            answers: answers,
            settings: sampleSettings(),
            exportedAt: date(2026, 11, 29)
        )
        let data = try Export.encode(doc)

        let container = try ModelContainer(
            for: Habit.self, Answer.self, AppSettings.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        try Export.applyImport(data, into: context)

        let imported = try context.fetch(FetchDescriptor<Answer>())
        let editedImported = imported.first { $0.editedAt != nil }
        XCTAssertNotNil(editedImported)
        XCTAssertEqual(editedImported?.habitId, editedSource?.habitId)
        XCTAssertEqual(editedImported?.day, editedSource?.day)
        XCTAssertEqual(editedImported?.value, editedSource?.value)
        XCTAssertEqual(editedImported?.editedAt, editedSource?.editedAt)
        XCTAssertEqual(editedImported?.answeredAt, editedSource?.answeredAt)
    }
}
