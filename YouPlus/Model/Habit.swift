import Foundation
import SwiftData

@Model
final class Habit {
    var id: UUID
    var name: String
    var icon: String
    var colorRaw: String
    var benefit: String?
    var question: String
    /// JSON-encoded Schedule. SwiftData stores raw Data reliably; use `schedule`.
    var scheduleData: Data
    /// Minutes since midnight. Shown on Today; v1 does not fire its own notification.
    var time: Int?
    var createdAt: Date
    var pausedAt: Date?
    var sortOrder: Int

    init(
        id: UUID = UUID(),
        name: String,
        icon: String,
        color: HabitColor,
        benefit: String?,
        question: String,
        schedule: Schedule,
        time: Int?,
        createdAt: Date,
        pausedAt: Date?,
        sortOrder: Int
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.colorRaw = color.rawValue
        self.benefit = benefit
        self.question = question
        self.scheduleData = (try? JSONEncoder().encode(schedule)) ?? Data()
        self.time = time
        self.createdAt = createdAt
        self.pausedAt = pausedAt
        self.sortOrder = sortOrder
    }

    @Transient
    var color: HabitColor {
        get { HabitColor(rawValue: colorRaw) ?? .teal }
        set { colorRaw = newValue.rawValue }
    }

    @Transient
    var schedule: Schedule {
        get { (try? JSONDecoder().decode(Schedule.self, from: scheduleData)) ?? .daily }
        set { scheduleData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }
}
