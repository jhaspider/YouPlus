import XCTest
@testable import YouPlus

final class RoastPromptTests: XCTestCase {

    // MARK: - system prompt

    func testSystemPromptMentionsAllHardRules() {
        let prompt = RoastPrompt.systemPrompt(level: .spicy, regionCode: "en_GB")
        for rule in [
            "never the person",
            "looks, body, weight",
            "One or two short sentences",
            "grounded in the numbers",
            "Did/Missed",
            "No slurs"
        ] {
            XCTAssertTrue(
                prompt.contains(rule),
                "System prompt should mention SPEC §8 rule \"\(rule)\": \(prompt)"
            )
        }
    }

    func testSystemPromptNamesTheLevel() {
        XCTAssertTrue(
            RoastPrompt.systemPrompt(level: .savage, regionCode: "en_GB").contains("savage")
        )
        XCTAssertTrue(
            RoastPrompt.systemPrompt(level: .mild, regionCode: "en_GB").contains("mild")
        )
    }

    func testSystemPromptAsksForJSONOnly() {
        let prompt = RoastPrompt.systemPrompt(level: .spicy, regionCode: "en_GB")
        XCTAssertTrue(prompt.contains("JSON ONLY"))
        XCTAssertTrue(prompt.contains("headline"))
        XCTAssertTrue(prompt.contains("gifQuery"))
        XCTAssertTrue(prompt.contains("morning"))
        XCTAssertTrue(prompt.contains("evening"))
    }

    func testSystemPromptSpellingSwitchesWithRegion() {
        XCTAssertTrue(
            RoastPrompt.systemPrompt(level: .spicy, regionCode: "en_US")
                .contains("US English")
        )
        XCTAssertTrue(
            RoastPrompt.systemPrompt(level: .spicy, regionCode: "en_GB")
                .contains("British English")
        )
    }

    // MARK: - user message

    func testUserMessageCarriesTonightAndPerHabitNumbers() {
        let input = RoastPrompt.Input(
            level: .spicy,
            regionCode: "en_GB",
            tonightDid: 3,
            tonightDue: 5,
            habits: [
                .init(name: "Walk", did14: 12, due14: 14),
                .init(name: "Drink water", did14: 2, due14: 14)
            ]
        )
        let message = RoastPrompt.userMessage(input)
        XCTAssertTrue(message.contains("3 of 5"))
        XCTAssertTrue(message.contains("Walk: 12 of 14"))
        XCTAssertTrue(message.contains("Drink water: 2 of 14"))
    }

    func testUserMessageOmitsHabitBlockWhenEmpty() {
        let input = RoastPrompt.Input(
            level: .mild, regionCode: "en_GB",
            tonightDid: 0, tonightDue: 3, habits: []
        )
        let message = RoastPrompt.userMessage(input)
        XCTAssertFalse(message.contains("per habit"))
        XCTAssertTrue(message.contains("0 of 3"))
    }

    func testUserMessageDoesNotLeakIdentifiers() {
        let habitId = UUID()
        let input = RoastPrompt.Input(
            level: .spicy, regionCode: "en_GB",
            tonightDid: 2, tonightDue: 4,
            habits: [.init(name: "Walk", did14: 10, due14: 14)]
        )
        let message = RoastPrompt.userMessage(input)
        // No UUIDs (habit IDs stay on the phone per SPEC §8).
        XCTAssertFalse(message.contains(habitId.uuidString))
        // No clock times — the LLM gets numbers, not when the user checked in.
        let clockPattern = try! NSRegularExpression(pattern: "\\b\\d{1,2}:\\d{2}\\b")
        let range = NSRange(message.startIndex..<message.endIndex, in: message)
        XCTAssertEqual(
            clockPattern.numberOfMatches(in: message, range: range), 0,
            "Prompt leaked a clock time: \(message)"
        )
        // No "device" / "location" strings slipped in.
        XCTAssertFalse(message.lowercased().contains("device"))
        XCTAssertFalse(message.lowercased().contains("location"))
    }

    // MARK: - RoastReply decoding

    func testReplyDecodesDirectJSON() {
        let json = """
        {
          "headline": "Mid, but rising.",
          "roast": "Water: 2 of 14. Receipts don't lie.",
          "gifQuery": "glass of water sliding",
          "projection": "At this pace, Walk is automatic by 31 May.",
          "morning": "4 on today: Walk, Water, Read, Phone down at 10.",
          "evening": "Check-in's open. 5 questions. Be honest, we can tell."
        }
        """
        let reply = RoastReply.decode(from: json)
        XCTAssertNotNil(reply)
        XCTAssertEqual(reply?.headline, "Mid, but rising.")
        XCTAssertEqual(reply?.gifQuery, "glass of water sliding")
    }

    func testReplyDecodesWhenWrappedInProse() {
        let text = """
        Sure, here's your JSON:
        ```json
        {
          "headline": "Solid.",
          "roast": "Nice.",
          "gifQuery": "thumbs up",
          "projection": "On track.",
          "morning": "5 on today.",
          "evening": "Open."
        }
        ```
        """
        let reply = RoastReply.decode(from: text)
        XCTAssertNotNil(reply)
        XCTAssertEqual(reply?.headline, "Solid.")
    }

    func testReplyRejectsGarbage() {
        XCTAssertNil(RoastReply.decode(from: "nothing like JSON"))
    }

    func testReplyIgnoresBracesInsideStrings() {
        // The "roast" field contains `}` which the balanced scanner must
        // treat as part of the string, not as the object close.
        let tricky = """
        {
          "headline": "Nice}",
          "roast": "You said }{ not me.",
          "gifQuery": "shrug",
          "projection": "On track.",
          "morning": "4 on today.",
          "evening": "Check-in's open."
        }
        """
        let reply = RoastReply.decode(from: tricky)
        XCTAssertNotNil(reply)
        XCTAssertEqual(reply?.roast, "You said }{ not me.")
    }

    func testReplyIgnoresTrailingBraceInProse() {
        let trailing = """
        {
          "headline": "Solid.",
          "roast": "Nice.",
          "gifQuery": "thumbs up",
          "projection": "On track.",
          "morning": "5 on today.",
          "evening": "Open."
        }

        Hope that helps!}
        """
        let reply = RoastReply.decode(from: trailing)
        XCTAssertEqual(reply?.headline, "Solid.")
    }

    func testSystemPromptDemandsBareJSON() {
        let prompt = RoastPrompt.systemPrompt(level: .spicy, regionCode: "en_GB")
        XCTAssertTrue(prompt.contains("must begin with `{`"))
        XCTAssertTrue(prompt.contains("end with `}`"))
        XCTAssertTrue(prompt.contains("No code fences"))
    }

    func testReplyRoundTripsThroughString() {
        let original = RoastReply(
            headline: "Mid.",
            roast: "Water: 2/14.",
            gifQuery: "pouring water",
            projection: "Walk automatic 31 May.",
            morning: "4 on today.",
            evening: "5 questions."
        )
        let encoded = original.encode()
        XCTAssertNotNil(encoded)
        XCTAssertEqual(RoastReply.decode(from: encoded!), original)
    }
}
