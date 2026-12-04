import Foundation

/// SPEC §4 "Today header": "If any answers are waiting to be exported for
/// longer than 7 days, that line becomes the export reminder in the Warning
/// colour instead." Pure helpers so the view just reads a flag.
enum ExportReminder {
    static let staleDays = 7

    /// True when at least one unexported answer (recorded or edited after the
    /// last export, or everything if there has never been one) has been
    /// waiting longer than `staleDays`.
    static func shouldShowReminder(
        answers: [Answer],
        lastExportedAt: Date?,
        now: Date = .now
    ) -> Bool {
        let threshold = now.addingTimeInterval(-TimeInterval(staleDays) * 86_400)
        return answers.contains { answer in
            let activity = answer.editedAt ?? answer.answeredAt
            if let last = lastExportedAt, activity <= last { return false }
            return activity < threshold
        }
    }

    /// Count of distinct answered days that are still waiting to be exported,
    /// used in the Warning header line ("N nights waiting to export.").
    static func unexportedDayCount(
        answers: [Answer],
        lastExportedAt: Date?,
        calendar: Calendar = .current
    ) -> Int {
        let days: [Date] = answers.compactMap { answer in
            let activity = answer.editedAt ?? answer.answeredAt
            if let last = lastExportedAt, activity <= last { return nil }
            return calendar.startOfDay(for: answer.day)
        }
        return Set(days).count
    }

    /// Warning line for the Today header. "1 night waiting to export." / "3 nights...".
    static func reminderLine(dayCount: Int) -> String {
        let noun = dayCount == 1 ? "night" : "nights"
        return "\(dayCount) \(noun) waiting to export."
    }
}
