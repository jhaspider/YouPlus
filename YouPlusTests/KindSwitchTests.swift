import XCTest
@testable import YouPlus

final class KindSwitchTests: XCTestCase {

    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d))!
    }

    private func night(_ day: Date, _ did: Int, _ due: Int) -> KindSwitch.Night {
        KindSwitch.Night(day: day, didCount: did, totalDue: due)
    }

    // MARK: - rough run

    func testRoughRunFiresAfterThreeLowNightsInARow() {
        let tonight = date(2026, 11, 29)
        // Tonight 1/5, previous two also below 1/3.
        let history = [
            night(date(2026, 11, 28), 1, 5), // 20%
            night(date(2026, 11, 27), 0, 5)  // 0%
        ]
        XCTAssertTrue(KindSwitch.shouldApply(
            today: tonight, tonightDid: 1, tonightDue: 5,
            history: history, calendar: calendar
        ))
    }

    func testRoughRunDoesNotFireWithOnlyTwoLowNights() {
        let tonight = date(2026, 11, 29)
        let history = [
            night(date(2026, 11, 28), 1, 5) // Only one prior low night.
        ]
        XCTAssertFalse(KindSwitch.shouldApply(
            today: tonight, tonightDid: 1, tonightDue: 5,
            history: history, calendar: calendar
        ))
    }

    func testRoughRunBrokenByAnyGoodNight() {
        let tonight = date(2026, 11, 29)
        let history = [
            night(date(2026, 11, 28), 4, 5), // Good — breaks the run.
            night(date(2026, 11, 27), 0, 5)
        ]
        XCTAssertFalse(KindSwitch.shouldApply(
            today: tonight, tonightDid: 1, tonightDue: 5,
            history: history, calendar: calendar
        ))
    }

    func testRoughRunNeedsTonightToBeLowToo() {
        let tonight = date(2026, 11, 29)
        let history = [
            night(date(2026, 11, 28), 0, 5),
            night(date(2026, 11, 27), 0, 5)
        ]
        XCTAssertFalse(KindSwitch.shouldApply(
            today: tonight, tonightDid: 4, tonightDue: 5, // tonight is good
            history: history, calendar: calendar
        ))
    }

    func testOneThirdExactlyIsNotLessThanOneThird() {
        // 2/6 = exactly 1/3. SPEC says "less than a third" — strictly less.
        let tonight = date(2026, 11, 29)
        let history = [
            night(date(2026, 11, 28), 2, 6),
            night(date(2026, 11, 27), 2, 6)
        ]
        XCTAssertFalse(KindSwitch.shouldApply(
            today: tonight, tonightDid: 2, tonightDue: 6,
            history: history, calendar: calendar
        ))
    }

    func testDueZeroDoesNotCountAsLow() {
        // Degenerate night with nothing due — shouldn't count towards a run.
        let tonight = date(2026, 11, 29)
        let history = [
            night(date(2026, 11, 28), 0, 0),
            night(date(2026, 11, 27), 1, 5)
        ]
        XCTAssertFalse(KindSwitch.shouldApply(
            today: tonight, tonightDid: 1, tonightDue: 5,
            history: history, calendar: calendar
        ))
    }

    // MARK: - first night back

    func testFirstNightBackAfterThreePlusDaysAway() {
        let tonight = date(2026, 11, 29)
        let history = [
            night(date(2026, 11, 25), 4, 5) // Four days ago — gap of 4.
        ]
        XCTAssertTrue(KindSwitch.shouldApply(
            today: tonight, tonightDid: 5, tonightDue: 5, // even a perfect night
            history: history, calendar: calendar
        ))
    }

    func testTwoDayGapDoesNotTriggerFirstNightBack() {
        let tonight = date(2026, 11, 29)
        let history = [
            night(date(2026, 11, 27), 4, 5) // Gap of 2 days.
        ]
        XCTAssertFalse(KindSwitch.shouldApply(
            today: tonight, tonightDid: 3, tonightDue: 5,
            history: history, calendar: calendar
        ))
    }

    func testGapExactlyThreeDaysFiresFirstNightBack() {
        let tonight = date(2026, 11, 29)
        let history = [
            night(date(2026, 11, 26), 4, 5) // Gap of 3 days.
        ]
        XCTAssertTrue(KindSwitch.shouldApply(
            today: tonight, tonightDid: 3, tonightDue: 5,
            history: history, calendar: calendar
        ))
    }

    func testEmptyHistoryDoesNotFireFirstNightBack() {
        // First check-in ever — not a "back after a gap".
        let tonight = date(2026, 11, 29)
        XCTAssertFalse(KindSwitch.shouldApply(
            today: tonight, tonightDid: 3, tonightDue: 5,
            history: [], calendar: calendar
        ))
    }
}
