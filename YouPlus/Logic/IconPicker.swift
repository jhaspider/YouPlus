import Foundation

/// The nine preset habits from SPEC §7.
struct HabitPreset {
    let name: String
    let icon: String
    let color: HabitColor
    let benefit: String
    let question: String
}

enum IconPicker {
    static let neutralIcon = "star"
    static let defaultQuestion = "Did you do it today?"

    static let presets: [HabitPreset] = [
        .init(name: "Walk",             icon: "figure.walk",         color: .teal,   benefit: "Lifts your mood and energy",            question: "Did you get out and move?"),
        .init(name: "Drink water",      icon: "drop",                color: .blue,   benefit: "Fewer headaches, steadier focus",       question: "Around 8 glasses?"),
        .init(name: "Sleep by 11",      icon: "moon",                color: .indigo, benefit: "Sharper mornings, calmer days",         question: "In bed before 11 last night?"),
        .init(name: "Read 20 minutes",  icon: "book",                color: .amber,  benefit: "A quieter mind before bed",             question: "A book, not a feed?"),
        .init(name: "Phone down at 10", icon: "iphone",              color: .rose,   benefit: "Fall asleep sooner",                    question: "Screens off by 10?"),
        .init(name: "Work out",         icon: "dumbbell",            color: .olive,  benefit: "More energy, stronger heart",           question: "Did you train today?"),
        .init(name: "Meditate",         icon: "figure.mind.and.body", color: .indigo, benefit: "Less stress, more patience",           question: "A few quiet minutes?"),
        .init(name: "Call family",      icon: "phone",               color: .amber,  benefit: "Feel closer to the people you love",    question: "Did you call them?"),
        .init(name: "Review spending",  icon: "creditcard",          color: .olive,  benefit: "No surprises at month end",             question: "Looked at the month?"),
    ]

    struct Choice {
        var icon: String
        var color: HabitColor
        var benefit: String?
        var question: String
    }

    /// Picks icon + colour + optional benefit + question for a habit name.
    /// If `name` matches a preset (case-insensitive, trimmed), uses the preset.
    /// Otherwise uses a neutral icon and the next unused colour from `existingColors`.
    static func pick(for name: String, existingColors: [HabitColor]) -> Choice {
        let normalized = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let preset = presets.first(where: { $0.name.lowercased() == normalized }) {
            return Choice(
                icon: preset.icon,
                color: preset.color,
                benefit: preset.benefit,
                question: preset.question
            )
        }
        return Choice(
            icon: neutralIcon,
            color: nextUnusedColor(after: existingColors),
            benefit: nil,
            question: defaultQuestion
        )
    }

    static func nextUnusedColor(after used: [HabitColor]) -> HabitColor {
        let counts = Dictionary(grouping: used, by: { $0 }).mapValues(\.count)
        // Pick the colour with the fewest uses, breaking ties by palette order.
        return HabitColor.allCases.min { (a, b) in
            let ca = counts[a, default: 0]
            let cb = counts[b, default: 0]
            if ca != cb { return ca < cb }
            return paletteOrder(a) < paletteOrder(b)
        } ?? .teal
    }

    private static func paletteOrder(_ c: HabitColor) -> Int {
        switch c {
        case .teal:   return 0
        case .indigo: return 1
        case .blue:   return 2
        case .amber:  return 3
        case .rose:   return 4
        case .olive:  return 5
        }
    }
}
