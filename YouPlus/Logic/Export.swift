import Foundation
import SwiftData

struct HabitDTO: Codable, Equatable {
    var id: UUID
    var name: String
    var icon: String
    var color: HabitColor
    var benefit: String?
    var question: String
    var schedule: Schedule
    var time: Int?
    var createdAt: Date
    /// Optional on decode so older v1 exports without the field still load.
    var startDate: Date?
    /// Optional on decode so older v1 exports without the field still load;
    /// defaults to `.sameDay` on the model side when missing.
    var asksAbout: AsksAbout?
    var pausedAt: Date?
    var sortOrder: Int
}

struct AnswerDTO: Codable, Equatable {
    var habitId: UUID
    var day: Date
    var value: AnswerValue
    var answeredAt: Date
    var editedAt: Date?
}

struct SettingsDTO: Codable, Equatable {
    var checkInTime: Int
    var appearance: AppAppearance
    var lastExportedAt: Date?
    /// Optional for backward compatibility with older v1 exports.
    var morningOn: Bool?
    var morningTime: Int?
    var roastLevel: RoastLevel?
    var roastGIFs: Bool?
}

struct ExportDocument: Codable, Equatable {
    var version: Int
    var exportedAt: Date
    var habits: [HabitDTO]
    var answers: [AnswerDTO]
    var settings: SettingsDTO
}

enum Export {
    static let currentVersion = 1

    static func makeDocument(
        habits: [Habit],
        answers: [Answer],
        settings: AppSettings?,
        exportedAt: Date = .now
    ) -> ExportDocument {
        ExportDocument(
            version: currentVersion,
            exportedAt: exportedAt,
            habits: habits.map(HabitDTO.init(from:)),
            answers: answers.map(AnswerDTO.init(from:)),
            settings: settings.map(SettingsDTO.init(from:)) ?? SettingsDTO(
                checkInTime: 21 * 60 + 30,
                appearance: .system,
                lastExportedAt: nil,
                morningOn: true,
                morningTime: 8 * 60,
                roastLevel: .spicy,
                roastGIFs: true
            )
        )
    }

    static func encode(_ document: ExportDocument) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(document)
    }

    static func decode(_ data: Data) throws -> ExportDocument {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(ExportDocument.self, from: data)
    }

    static func applyImport(_ data: Data, into context: ModelContext) throws {
        let document = try decode(data)
        try context.delete(model: Habit.self)
        try context.delete(model: Answer.self)
        try context.delete(model: AppSettings.self)
        for h in document.habits { context.insert(h.model) }
        for a in document.answers { context.insert(a.model) }
        context.insert(document.settings.model)
        try context.save()
    }

    static func fileName(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        return "youplus-export-\(formatter.string(from: date)).json"
    }
}

private extension HabitDTO {
    init(from habit: Habit) {
        self.init(
            id: habit.id,
            name: habit.name,
            icon: habit.icon,
            color: habit.color,
            benefit: habit.benefit,
            question: habit.question,
            schedule: habit.schedule,
            time: habit.time,
            createdAt: habit.createdAt,
            startDate: habit.startDate,
            asksAbout: habit.asksAbout,
            pausedAt: habit.pausedAt,
            sortOrder: habit.sortOrder
        )
    }

    var model: Habit {
        Habit(
            id: id,
            name: name,
            icon: icon,
            color: color,
            benefit: benefit,
            question: question,
            schedule: schedule,
            time: time,
            createdAt: createdAt,
            startDate: startDate,
            asksAbout: asksAbout ?? .sameDay,
            pausedAt: pausedAt,
            sortOrder: sortOrder
        )
    }
}

private extension AnswerDTO {
    init(from answer: Answer) {
        self.init(
            habitId: answer.habitId,
            day: answer.day,
            value: answer.value,
            answeredAt: answer.answeredAt,
            editedAt: answer.editedAt
        )
    }

    var model: Answer {
        Answer(
            habitId: habitId,
            day: day,
            value: value,
            answeredAt: answeredAt,
            editedAt: editedAt
        )
    }
}

private extension SettingsDTO {
    init(from settings: AppSettings) {
        self.init(
            checkInTime: settings.checkInTime,
            appearance: settings.appearance,
            lastExportedAt: settings.lastExportedAt,
            morningOn: settings.isMorningOn,
            morningTime: settings.morningTime,
            roastLevel: settings.roastLevel,
            roastGIFs: settings.isRoastGIFsOn
        )
    }

    var model: AppSettings {
        AppSettings(
            checkInTime: checkInTime,
            appearance: appearance,
            lastExportedAt: lastExportedAt,
            morningOn: morningOn ?? true,
            morningTime: morningTime ?? (8 * 60),
            roastLevel: roastLevel ?? .spicy,
            roastGIFs: roastGIFs ?? true
        )
    }
}
