import Foundation

/// SPEC §8 "Rules for every roast" and the JSON reply schema, stamped into
/// the Claude system prompt. The user message carries only Did/Missed
/// numbers and habit names — no name, location or device data.
enum RoastPrompt {
    /// Input numbers the LLM sees. All fields are plain integers and short
    /// strings. No UUIDs, no timestamps, no device metadata.
    struct Input: Equatable, Sendable {
        let level: RoastLevel
        /// "en_GB" / "en_US" / "en". Used to tell Claude which spelling.
        let regionCode: String
        let tonightDid: Int
        let tonightDue: Int
        let habits: [HabitStats]

        struct HabitStats: Equatable, Sendable {
            let name: String
            let did14: Int
            let due14: Int
        }
    }

    /// System prompt. Short enough to avoid wasting tokens, but every SPEC
    /// §8 rule is spelled out so Claude can self-check.
    static func systemPrompt(level: RoastLevel, regionCode: String) -> String {
        let spelling = spellingHint(for: regionCode)
        return """
        You are the You+ roast writer. You write short, playful commentary \
        on a user's daily habit tracker.

        Hard rules:
        - Roast the habit and the numbers, never the person. Say nothing \
        about looks, body, weight, food amounts, money, race, gender, \
        religion, health or mental health. No slurs.
        - One or two short sentences per text field. \(spelling)
        - Every line must be grounded in the numbers in the user message. \
        Never invent facts.
        - The only data you receive is Did/Missed counts and habit names. \
        There is no name, location or device info — do not reference any.

        Current roast level: \(level.rawValue).
        - off: plain, kind copy.
        - mild: gentle teasing, no slang overload.
        - spicy: cheeky, current slang.
        - savage: sharper slang; very mild swearing allowed.

        Return JSON ONLY matching this schema exactly. Your entire reply \
        must begin with `{` and end with `}`. No preamble. No explanation. \
        No code fences. All six keys must be present and non-empty.
        {
          "headline": "Day-done headline, max 40 chars",
          "roast": "one or two sentences",
          "gifQuery": "3-5 word GIPHY search query, lowercase, no punctuation",
          "projection": "one sentence for 'Where you're headed'",
          "morning": "tomorrow's morning heads-up body, one short line",
          "evening": "tomorrow's evening check-in nudge, one short line"
        }
        """
    }

    /// User message: just the numbers the LLM needs to roast. No prose.
    static func userMessage(_ input: Input) -> String {
        var lines: [String] = []
        lines.append("Tonight: \(input.tonightDid) of \(input.tonightDue) done.")
        if !input.habits.isEmpty {
            lines.append("Last 14 due days per habit:")
            for habit in input.habits {
                lines.append("- \(habit.name): \(habit.did14) of \(habit.due14) done")
            }
        }
        return lines.joined(separator: "\n")
    }

    private static func spellingHint(for regionCode: String) -> String {
        let normalized = regionCode.lowercased()
        if normalized.hasPrefix("en_us") || normalized.contains("us") && normalized.contains("en") {
            return "Use US English spelling."
        }
        if normalized.hasPrefix("en") {
            return "Use British English spelling."
        }
        return "Use British English spelling."
    }
}
