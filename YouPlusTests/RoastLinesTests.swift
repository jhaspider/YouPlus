import XCTest
@testable import YouPlus

final class RoastLinesTests: XCTestCase {

    private func ctx(
        did: Int = 3, due: Int = 5,
        worst: String? = "Drink water", worstDid: Int = 2, worstDue: Int = 14
    ) -> RoastLines.Context {
        RoastLines.Context(
            didCount: did, totalDue: due,
            worstHabitName: worst, worstDid: worstDid, worstDue: worstDue
        )
    }

    // MARK: - at-least-20-lines rule (SPEC §8)

    func testEachLevelHasAtLeastTwentyUniqueLinesWithFullContext() {
        for level in [RoastLevel.mild, .spicy, .savage] {
            var lines = Set<String>()
            // Sweep 40 seeds — pool is 22 templates, so this covers rotation.
            for seed in 0..<40 {
                lines.insert(RoastLines.pick(level: level, context: ctx(), seed: seed))
            }
            XCTAssertGreaterThanOrEqual(
                lines.count, 20,
                "Level \(level.label) should have ≥ 20 distinct lines, got \(lines.count)"
            )
        }
    }

    // MARK: - template filling

    func testLineContainsTonightNumbers() {
        // Pick a general (no-worst) template deterministically: pool starts
        // with "Tonight: {tonightDid}/{tonightDue}. A quiet win is still a win."
        let line = RoastLines.pick(
            level: .mild, context: ctx(did: 4, due: 7, worst: nil), seed: 0
        )
        XCTAssertTrue(line.contains("4/7") || line.contains("4 of 7"),
                      "Line should carry tonight's numbers: \(line)")
    }

    func testLineUsesWorstHabitWhenAvailable() {
        // Seed walks the templates; find a seed that yields a {worst}-template
        // and confirm substitution.
        var sawWorst = false
        for seed in 0..<40 {
            let line = RoastLines.pick(
                level: .spicy,
                context: ctx(did: 3, due: 5, worst: "Drink water", worstDid: 2, worstDue: 14),
                seed: seed
            )
            if line.contains("Drink water") {
                sawWorst = true
                XCTAssertFalse(line.contains("{"), "No unresolved tokens: \(line)")
                break
            }
        }
        XCTAssertTrue(sawWorst, "At least one spicy seed should surface worst habit name")
    }

    func testTemplatesWithoutWorstHabitStillRenderWhenNil() {
        // With worst == nil, picker must skip worst-only templates.
        for seed in 0..<40 {
            let line = RoastLines.pick(
                level: .savage,
                context: ctx(did: 1, due: 4, worst: nil),
                seed: seed
            )
            XCTAssertFalse(
                line.contains("{worst"),
                "Picker must not surface worst-habit templates when worst is nil: \(line)"
            )
            XCTAssertFalse(line.contains("your weakest habit"),
                           "Nil-worst templates shouldn't need the fallback phrase: \(line)")
        }
    }

    // MARK: - seed rotation

    func testSameSeedSameLine() {
        let a = RoastLines.pick(level: .spicy, context: ctx(), seed: 7)
        let b = RoastLines.pick(level: .spicy, context: ctx(), seed: 7)
        XCTAssertEqual(a, b)
    }

    func testDifferentSeedCanGiveDifferentLine() {
        let a = RoastLines.pick(level: .spicy, context: ctx(), seed: 0)
        let b = RoastLines.pick(level: .spicy, context: ctx(), seed: 1)
        XCTAssertNotEqual(a, b, "Bumping seed should rotate pool")
    }

    func testNegativeSeedStillValid() {
        // "Roast me harder" at Savage keeps the same level but could pass a
        // hashed seed. Picker must handle negative mod gracefully.
        let line = RoastLines.pick(level: .savage, context: ctx(), seed: -3)
        XCTAssertFalse(line.isEmpty)
    }

    // MARK: - off level

    func testOffFallsBackToMildPool() {
        let a = RoastLines.pick(level: .off, context: ctx(), seed: 2)
        let b = RoastLines.pick(level: .mild, context: ctx(), seed: 2)
        XCTAssertEqual(a, b, "Off reuses Mild so previews still render a sample")
    }

    // MARK: - kind switch line

    func testKindLineIsStable() {
        let a = RoastLines.kindLine(seed: 3)
        let b = RoastLines.kindLine(seed: 3)
        XCTAssertEqual(a, b)
    }

    func testKindLineRotates() {
        var set = Set<String>()
        for seed in 0..<12 { set.insert(RoastLines.kindLine(seed: seed)) }
        XCTAssertGreaterThanOrEqual(set.count, 3, "Kind pool should offer several lines")
    }

    func testKindLineIsWarmNotSpicy() {
        for seed in 0..<12 {
            let line = RoastLines.kindLine(seed: seed)
            XCTAssertFalse(line.contains("Bestie"))
            XCTAssertFalse(line.contains("ghosting"))
        }
    }
}
