import Foundation
import SwiftData

enum AnswerValue: String, Codable, Sendable {
    case did
    case missed
}

@Model
final class Answer {
    var habitId: UUID
    /// Start of the local calendar day the answer is about.
    var day: Date
    var valueRaw: String
    var answeredAt: Date
    var editedAt: Date?

    init(
        habitId: UUID,
        day: Date,
        value: AnswerValue,
        answeredAt: Date = .now,
        editedAt: Date? = nil
    ) {
        self.habitId = habitId
        self.day = day
        self.valueRaw = value.rawValue
        self.answeredAt = answeredAt
        self.editedAt = editedAt
    }

    @Transient
    var value: AnswerValue {
        get { AnswerValue(rawValue: valueRaw) ?? .missed }
        set { valueRaw = newValue.rawValue }
    }
}
