import XCTest
@testable import YouPlus

final class EditWindowTests: XCTestCase {

    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int, _ hh: Int = 0, _ mm: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: hh, minute: mm))!
    }

    // MARK: - isEditable boundaries

    func testEditableJustBeforeNoonTheNextDay() {
        let day = date(2026, 1, 10)
        let justBeforeNoon = date(2026, 1, 11, 11, 59)
        XCTAssertTrue(EditWindow.isEditable(day: day, now: justBeforeNoon, calendar: calendar))
    }

    func testLockedAtNoonTheNextDay() {
        let day = date(2026, 1, 10)
        let noonSharp = date(2026, 1, 11, 12, 0)
        XCTAssertFalse(EditWindow.isEditable(day: day, now: noonSharp, calendar: calendar))
    }

    func testLockedJustAfterNoonTheNextDay() {
        let day = date(2026, 1, 10)
        let justAfter = date(2026, 1, 11, 12, 1)
        XCTAssertFalse(EditWindow.isEditable(day: day, now: justAfter, calendar: calendar))
    }

    // MARK: - across midnight

    func testEditableLateOnTheSameDay() {
        let day = date(2026, 1, 10)
        let elevenPM = date(2026, 1, 10, 23, 0)
        XCTAssertTrue(EditWindow.isEditable(day: day, now: elevenPM, calendar: calendar))
    }

    func testEditableJustAfterMidnight() {
        let day = date(2026, 1, 10)
        let oneMinuteAfterMidnight = date(2026, 1, 11, 0, 1)
        XCTAssertTrue(EditWindow.isEditable(day: day, now: oneMinuteAfterMidnight, calendar: calendar))
    }

    func testEditableAnswersForDifferentDaysLockIndependently() {
        let yesterday = date(2026, 1, 10)
        let today = date(2026, 1, 11)
        let at1pm = date(2026, 1, 11, 13, 0)
        // Yesterday's answers have locked, today's are still open.
        XCTAssertFalse(EditWindow.isEditable(day: yesterday, now: at1pm, calendar: calendar))
        XCTAssertTrue(EditWindow.isEditable(day: today, now: at1pm, calendar: calendar))
    }

    // MARK: - isBeforeNoonToday

    func testBeforeNoonToday() {
        let elevenAM = date(2026, 1, 11, 11, 59)
        XCTAssertTrue(EditWindow.isBeforeNoonToday(now: elevenAM, calendar: calendar))
    }

    func testAtNoonTodayIsNotBefore() {
        let noon = date(2026, 1, 11, 12, 0)
        XCTAssertFalse(EditWindow.isBeforeNoonToday(now: noon, calendar: calendar))
    }

    func testAfterNoonToday() {
        let onePM = date(2026, 1, 11, 13, 0)
        XCTAssertFalse(EditWindow.isBeforeNoonToday(now: onePM, calendar: calendar))
    }
}
