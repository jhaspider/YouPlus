import Foundation

/// SPEC §4 "Progress": 7D / 30D / 90D switch. Drives the window length for
/// the big %, the chart and the "last N days" wording.
enum ProgressWindow: Int, CaseIterable, Identifiable, Sendable {
    case sevenDays = 7
    case thirtyDays = 30
    case ninetyDays = 90

    var id: Int { rawValue }

    /// The toggle label.
    var shortLabel: String {
        switch self {
        case .sevenDays:  return "7D"
        case .thirtyDays: return "30D"
        case .ninetyDays: return "90D"
        }
    }

    /// Phrase used in the "of habits done, last N days" subline.
    var subheadPhrase: String {
        switch self {
        case .sevenDays:  return "of habits done, last 7 days"
        case .thirtyDays: return "of habits done, last 30 days"
        case .ninetyDays: return "of habits done, last 90 days"
        }
    }

    var days: Int { rawValue }
}
