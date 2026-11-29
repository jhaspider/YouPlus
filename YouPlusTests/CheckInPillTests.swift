import XCTest
@testable import YouPlus

final class CheckInPillTests: XCTestCase {

    // MARK: - countdown text

    func testCountdownAboveOneHour() {
        // 9h 01m to go → "9h 01m" (zero-padded minutes, per SPEC).
        XCTAssertEqual(CheckInPill.countdownText(remainingMinutes: 9 * 60 + 1), "9h 01m")
    }

    func testCountdownExactHours() {
        XCTAssertEqual(CheckInPill.countdownText(remainingMinutes: 2 * 60), "2h 00m")
    }

    func testCountdownUnderOneHour() {
        XCTAssertEqual(CheckInPill.countdownText(remainingMinutes: 45), "45m")
    }

    func testCountdownAtZero() {
        XCTAssertEqual(CheckInPill.countdownText(remainingMinutes: 0), "0m")
    }

    // MARK: - fill percent

    func testFillPercentAtStart() {
        // 06:00 exactly → min clamp 2%.
        XCTAssertEqual(CheckInPill.fillPercent(minutesNow: 6 * 60, target: 21 * 60 + 30), 2)
    }

    func testFillPercentBeforeStart() {
        // Before 06:00 → clamped to 2%.
        XCTAssertEqual(CheckInPill.fillPercent(minutesNow: 5 * 60, target: 21 * 60 + 30), 2)
    }

    func testFillPercentAtTarget() {
        XCTAssertEqual(CheckInPill.fillPercent(minutesNow: 21 * 60 + 30, target: 21 * 60 + 30), 100)
    }

    func testFillPercentPastTarget() {
        XCTAssertEqual(CheckInPill.fillPercent(minutesNow: 23 * 60, target: 21 * 60 + 30), 100)
    }

    func testFillPercentHalfway() {
        // start=360, target=1290. Halfway = 825.
        XCTAssertEqual(CheckInPill.fillPercent(minutesNow: 825, target: 1290), 50)
    }

    // MARK: - state

    private func minutes(_ hh: Int, _ mm: Int = 0) -> Int { hh * 60 + mm }

    func testStateNothingDue() {
        let s = CheckInPill.state(
            dueCount: 0,
            answeredToday: 0,
            minutesNow: minutes(20),
            checkInTime: minutes(21, 30)
        )
        XCTAssertEqual(s, .nothingDue)
    }

    func testStateBeforeCheckIn() {
        let s = CheckInPill.state(
            dueCount: 3,
            answeredToday: 0,
            minutesNow: minutes(12, 30),
            checkInTime: minutes(21, 30)
        )
        XCTAssertEqual(s, .before(countdown: "9h 00m", fillPercent: 42))
    }

    func testStateOpen() {
        let s = CheckInPill.state(
            dueCount: 3,
            answeredToday: 1,
            minutesNow: minutes(22, 0),
            checkInTime: minutes(21, 30)
        )
        XCTAssertEqual(s, .open)
    }

    func testStateDoneWhenAllAnswered() {
        let s = CheckInPill.state(
            dueCount: 3,
            answeredToday: 3,
            minutesNow: minutes(22, 0),
            checkInTime: minutes(21, 30)
        )
        XCTAssertEqual(s, .done)
    }

    func testStateDoneEarlyEveningCountsToo() {
        // All answered, but it's still before the check-in time — still "done".
        let s = CheckInPill.state(
            dueCount: 2,
            answeredToday: 2,
            minutesNow: minutes(20, 0),
            checkInTime: minutes(21, 30)
        )
        XCTAssertEqual(s, .done)
    }
}
