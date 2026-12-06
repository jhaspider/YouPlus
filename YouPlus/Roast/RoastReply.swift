import Foundation

/// SPEC §8: the JSON object the Claude roast writer returns right after a
/// check-in. Day done uses `headline`, `roast`, `gifQuery` and `projection`;
/// `morning` and `evening` become tomorrow's notification texts.
struct RoastReply: Codable, Equatable, Sendable {
    let headline: String
    let roast: String
    let gifQuery: String
    let projection: String
    let morning: String
    let evening: String

    /// Lenient decode: Claude occasionally wraps JSON in prose or code
    /// fences. First try the whole text; otherwise find the first balanced
    /// `{…}` object (counting braces, respecting quoted strings) and try
    /// that. More robust than `lastIndex(of: "}")`, which can grab a stray
    /// closing brace from trailing commentary.
    static func decode(from text: String) -> RoastReply? {
        if let direct = try? JSONDecoder().decode(RoastReply.self, from: Data(text.utf8)) {
            return direct
        }
        guard let slice = firstJSONObject(in: text) else { return nil }
        return try? JSONDecoder().decode(RoastReply.self, from: Data(slice.utf8))
    }

    /// Returns the substring of the first top-level `{…}` object in `text`,
    /// or nil when no balanced object exists. Handles strings (`"…"`) and
    /// escapes so a `"}"` inside a string value doesn't close the object.
    private static func firstJSONObject(in text: String) -> String? {
        guard let open = text.firstIndex(of: "{") else { return nil }
        var depth = 0
        var inString = false
        var escape = false
        var index = open
        while index < text.endIndex {
            let ch = text[index]
            if escape {
                escape = false
            } else if inString && ch == "\\" {
                escape = true
            } else if ch == "\"" {
                inString.toggle()
            } else if !inString {
                if ch == "{" {
                    depth += 1
                } else if ch == "}" {
                    depth -= 1
                    if depth == 0 {
                        return String(text[open...index])
                    }
                }
            }
            index = text.index(after: index)
        }
        return nil
    }

    func encode() -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(self) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
