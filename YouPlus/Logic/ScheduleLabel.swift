import Foundation

enum ScheduleLabel {
    static func text(for schedule: Schedule) -> String {
        switch schedule {
        case .daily:
            return "Daily"
        case .weekdays:
            return "Weekdays"
        case .weekly(let days):
            return weeklyLabel(for: days)
        case .monthly:
            return "Monthly"
        case .yearly:
            return "Yearly"
        case .everyNDays(let n):
            return "Every \(n) days"
        }
    }

    private static func weeklyLabel(for days: [Weekday]) -> String {
        let sorted = days.sorted { ordering($0) < ordering($1) }
        if sorted.count == 1 {
            return pluralName(for: sorted[0])
        }
        return sorted.map(shortName(for:)).joined(separator: " ")
    }

    private static func ordering(_ day: Weekday) -> Int {
        // Mon = 0 … Sun = 6, matching how the design groups weeks.
        switch day {
        case .monday:    return 0
        case .tuesday:   return 1
        case .wednesday: return 2
        case .thursday:  return 3
        case .friday:    return 4
        case .saturday:  return 5
        case .sunday:    return 6
        }
    }

    private static func pluralName(for day: Weekday) -> String {
        switch day {
        case .monday:    return "Mondays"
        case .tuesday:   return "Tuesdays"
        case .wednesday: return "Wednesdays"
        case .thursday:  return "Thursdays"
        case .friday:    return "Fridays"
        case .saturday:  return "Saturdays"
        case .sunday:    return "Sundays"
        }
    }

    private static func shortName(for day: Weekday) -> String {
        switch day {
        case .monday:    return "Mon"
        case .tuesday:   return "Tue"
        case .wednesday: return "Wed"
        case .thursday:  return "Thu"
        case .friday:    return "Fri"
        case .saturday:  return "Sat"
        case .sunday:    return "Sun"
        }
    }
}
