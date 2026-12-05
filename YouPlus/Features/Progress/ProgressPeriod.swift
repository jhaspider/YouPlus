import Foundation

/// SPEC §4 "Progress": the three-way period selector shown in the top-right.
/// Each tap of the period button cycles This week → This month → This year
/// and then back to This week.
enum ProgressPeriod: Int, CaseIterable, Identifiable, Sendable {
    case week
    case month
    case year

    var id: Int { rawValue }

    /// Button label.
    var label: String {
        switch self {
        case .week:  return "This week"
        case .month: return "This month"
        case .year:  return "This year"
        }
    }

    /// Period that follows this one in the cycle.
    var next: ProgressPeriod {
        switch self {
        case .week:  return .month
        case .month: return .year
        case .year:  return .week
        }
    }

    /// Phrase under the big %. Year uses "since January" per SPEC. Month needs
    /// the live month name (e.g. "in November") — call `subheadPhrase(today:)`.
    func subheadPhrase(today: Date, calendar: Calendar = .current) -> String {
        switch self {
        case .week:
            return "of habits done this week"
        case .month:
            return "of habits done in \(monthName(from: today, calendar: calendar))"
        case .year:
            return "of habits done since January"
        }
    }

    /// Change wording suffix per SPEC §3 "Change":
    /// week → "vs last week"; month → "vs {last month}"; year → "since January".
    func changeSuffix(today: Date, calendar: Calendar = .current) -> String {
        switch self {
        case .week:
            return "vs last week"
        case .month:
            let previous = calendar.date(byAdding: .month, value: -1, to: today) ?? today
            return "vs \(monthName(from: previous, calendar: calendar))"
        case .year:
            return "since January"
        }
    }

    private func monthName(from date: Date, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "LLLL"
        return formatter.string(from: date)
    }
}
