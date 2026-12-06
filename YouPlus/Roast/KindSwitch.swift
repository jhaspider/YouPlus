import Foundation

/// SPEC §8 "Kind switch": skip the roast and send a warm line when either
/// trigger fires:
/// - **Rough run:** the three most recent check-in nights (including tonight)
///   are each less than one third done.
/// - **First night back:** the user hasn't checked in for 3+ days, measured
///   as the gap between tonight's date and the previous check-in's date.
enum KindSwitch {
    /// Number of check-in nights in a row that must stay below the threshold
    /// for the "rough run" trigger (SPEC §8).
    static let roughNightThreshold = 3
    /// Gap in calendar days that triggers "first night back".
    static let awayDays = 3

    /// A single past check-in night. Pass tonight's numbers through `today` /
    /// `tonightDid` / `tonightDue` — history is prior nights only.
    struct Night: Equatable, Sendable {
        let day: Date
        let didCount: Int
        let totalDue: Int
    }

    /// True when the kind switch should fire tonight.
    static func shouldApply(
        today: Date,
        tonightDid: Int,
        tonightDue: Int,
        history: [Night],
        calendar: Calendar = .current
    ) -> Bool {
        if firstNightBack(today: today, history: history, calendar: calendar) {
            return true
        }
        return roughRun(
            tonightDid: tonightDid, tonightDue: tonightDue, history: history
        )
    }

    // MARK: - triggers

    private static func firstNightBack(
        today: Date, history: [Night], calendar: Calendar
    ) -> Bool {
        guard let mostRecent = history.max(by: { $0.day < $1.day }) else {
            return false  // No prior check-ins: this is the first night ever.
        }
        let last = calendar.startOfDay(for: mostRecent.day)
        let tonight = calendar.startOfDay(for: today)
        let diff = calendar.dateComponents([.day], from: last, to: tonight).day ?? 0
        return diff >= awayDays
    }

    private static func roughRun(
        tonightDid: Int, tonightDue: Int, history: [Night]
    ) -> Bool {
        guard lessThanOneThird(did: tonightDid, due: tonightDue) else { return false }
        let needed = roughNightThreshold - 1  // tonight already counts
        let previous = history
            .sorted { $0.day > $1.day }
            .prefix(needed)
        guard previous.count == needed else { return false }
        return previous.allSatisfy { lessThanOneThird(did: $0.didCount, due: $0.totalDue) }
    }

    /// True when `did × 3 < due` — strictly less than one third.
    private static func lessThanOneThird(did: Int, due: Int) -> Bool {
        guard due > 0 else { return false }
        return did * 3 < due
    }
}
