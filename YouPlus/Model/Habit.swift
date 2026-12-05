import Foundation
import SwiftData

/// SPEC §2: which day's performance tonight's card asks about.
enum AsksAbout: String, Codable, Sendable, CaseIterable {
    /// Tonight's card asks about today ("Did you do it today?").
    case sameDay
    /// Tonight's card asks about yesterday ("Did you sleep by 11:30 last night?"),
    /// and the answer is saved for yesterday.
    case previousDay
}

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
    /// Earliest day the habit is due. Optional in storage so older records load;
    /// callers should read `effectiveStartDate`, which falls back to `createdAt`.
    var startDate: Date?
    /// `AsksAbout` raw value; optional for the same reason. Read `asksAbout`.
    var asksAboutRaw: String?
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
        startDate: Date? = nil,
        asksAbout: AsksAbout = .sameDay,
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
        self.startDate = startDate
        self.asksAboutRaw = asksAbout.rawValue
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

    /// SPEC §2: the habit is never due before this date. Older records that
    /// pre-date the field fall back to `createdAt`.
    @Transient
    var effectiveStartDate: Date {
        startDate ?? createdAt
    }

    @Transient
    var asksAbout: AsksAbout {
        get { asksAboutRaw.flatMap(AsksAbout.init(rawValue:)) ?? .sameDay }
        set { asksAboutRaw = newValue.rawValue }
    }
}
