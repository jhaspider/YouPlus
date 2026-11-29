import Foundation

/// Raw values match Calendar's Gregorian weekday numbering (Sun = 1 … Sat = 7).
enum Weekday: Int, Codable, CaseIterable, Sendable {
    case sunday = 1
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7
}

/// How often a habit is due. See SPEC §2.
enum Schedule: Codable, Equatable, Sendable {
    case daily
    case weekdays
    case weekly([Weekday])
    /// Day of month 1…31. Months shorter than the given day use their last day.
    case monthly(Int)
    /// Month 1…12 and day 1…31. In years where that day doesn't exist (29 Feb
    /// in a non-leap year), falls back to the last day of that month.
    case yearly(month: Int, day: Int)
    /// N between 2 and 30, counted from the habit's createdAt.
    case everyNDays(Int)
}
