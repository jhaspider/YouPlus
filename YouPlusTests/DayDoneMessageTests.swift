import XCTest
@testable import YouPlus

final class DayDoneMessageTests: XCTestCase {

    func testAllDidIsPerfect() {
        XCTAssertEqual(
            DayDoneMessage.make(did: 5, total: 5),
            DayDoneMessage(headline: "Perfect.", subline: "Every one, done.")
        )
        XCTAssertEqual(
            DayDoneMessage.make(did: 1, total: 1),
            DayDoneMessage(headline: "Perfect.", subline: "Every one, done.")
        )
    }

    func testHalfOrMoreIsSolid() {
        XCTAssertEqual(
            DayDoneMessage.make(did: 3, total: 5).headline, "Solid."
        )
        // Exactly half of an even total.
        XCTAssertEqual(
            DayDoneMessage.make(did: 2, total: 4).headline, "Solid."
        )
    }

    func testJustUnderHalfIsLogged() {
        // 2 of 5 = 40% < 50%.
        XCTAssertEqual(
            DayDoneMessage.make(did: 2, total: 5),
            DayDoneMessage(
                headline: "Logged.",
                subline: "Showing up counts. Tomorrow's a new card."
            )
        )
    }

    func testZeroDidIsLogged() {
        XCTAssertEqual(DayDoneMessage.make(did: 0, total: 3).headline, "Logged.")
    }

    func testEmptyTotalFallsBackToLogged() {
        XCTAssertEqual(DayDoneMessage.make(did: 0, total: 0).headline, "Logged.")
    }

    func testBoundaryOneOfTwoIsSolid() {
        // 1/2 = 50% → half-or-more → Solid.
        XCTAssertEqual(DayDoneMessage.make(did: 1, total: 2).headline, "Solid.")
    }

    func testBoundaryOneOfThreeIsLogged() {
        // 1/3 ≈ 33% → Logged.
        XCTAssertEqual(DayDoneMessage.make(did: 1, total: 3).headline, "Logged.")
    }
}
