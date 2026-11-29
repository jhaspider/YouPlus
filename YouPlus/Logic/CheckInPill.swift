import Foundation

enum CheckInPill {
    /// Window start used for the pill's background fill (SPEC: "a soft
    /// Did-coloured fill behind it grows from 06:00 to the check-in time").
    static let fillStartMinutes = 6 * 60

    enum State: Equatable {
        case nothingDue
        case before(countdown: String, fillPercent: Int)
        case open
        case done
    }

    static func state(
        dueCount: Int,
        answeredToday: Int,
        minutesNow: Int,
        checkInTime: Int
    ) -> State {
        if dueCount == 0 { return .nothingDue }
        if answeredToday >= dueCount { return .done }
        if minutesNow >= checkInTime { return .open }
        let remaining = max(0, checkInTime - minutesNow)
        return .before(
            countdown: countdownText(remainingMinutes: remaining),
            fillPercent: fillPercent(minutesNow: minutesNow, target: checkInTime)
        )
    }

    static func countdownText(remainingMinutes rem: Int) -> String {
        if rem <= 0 { return "0m" }
        let hours = rem / 60
        let minutes = rem % 60
        if hours > 0 {
            return String(format: "%dh %02dm", hours, minutes)
        }
        return "\(minutes)m"
    }

    static func fillPercent(minutesNow now: Int, target: Int) -> Int {
        let start = fillStartMinutes
        guard target > start else { return 100 }
        let raw = Double(now - start) / Double(target - start) * 100.0
        let rounded = Int(raw.rounded())
        return max(2, min(100, rounded))
    }
}
