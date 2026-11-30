import Foundation

/// Headline + subline pair on the Day done screen, per SPEC §4:
/// - all Did → "Perfect." · "Every one, done."
/// - half or more → "Solid." · "Your line went up today."
/// - fewer than half → "Logged." · "Showing up counts. Tomorrow's a new card."
///
/// `total == 0` falls through to the Logged copy; the screen shouldn't open
/// in that state, but we return a sensible default rather than crash.
struct DayDoneMessage: Equatable {
    let headline: String
    let subline: String

    static func make(did: Int, total: Int) -> DayDoneMessage {
        guard total > 0 else {
            return DayDoneMessage(
                headline: "Logged.",
                subline: "Showing up counts. Tomorrow's a new card."
            )
        }
        if did == total {
            return DayDoneMessage(headline: "Perfect.", subline: "Every one, done.")
        }
        if did * 2 >= total {
            return DayDoneMessage(headline: "Solid.", subline: "Your line went up today.")
        }
        return DayDoneMessage(
            headline: "Logged.",
            subline: "Showing up counts. Tomorrow's a new card."
        )
    }
}
