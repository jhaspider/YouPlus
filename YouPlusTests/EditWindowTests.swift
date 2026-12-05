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

    // MARK: - previous-day answer edit window (SPEC §3)

    private func answer(day: Date, answeredAt: Date) -> Answer {
        Answer(habitId: UUID(), day: day, value: .did, answeredAt: answeredAt)
    }

    func testSameDayAnswerLocksAtNoonAfterAnsweredAt() {
        // Walk · sameDay · answered Thu 21:30. Editable until noon Fri.
        let a = answer(
            day: date(2026, 1, 11),
            answeredAt: date(2026, 1, 11, 21, 30)
        )
        XCTAssertTrue(EditWindow.isEditable(
            answer: a, now: date(2026, 1, 12, 11, 59), calendar: calendar
        ))
        XCTAssertFalse(EditWindow.isEditable(
            answer: a, now: date(2026, 1, 12, 12, 0), calendar: calendar
        ))
    }

    func testPreviousDayAnswerUsesAnsweredAtNotAnswerDay() {
        // Sleep · previousDay. Answer is for Wed 10 Jan; the check-in happened
        // Thu 11 Jan at 21:30 (answeredAt). Deadline must be noon Fri 12 Jan,
        // not noon Thu 11 (which would already be past at 21:30 Thu).
        let a = answer(
            day: date(2026, 1, 10),
            answeredAt: date(2026, 1, 11, 21, 30)
        )
        // Right after the check-in: open.
        XCTAssertTrue(EditWindow.isEditable(
            answer: a, now: date(2026, 1, 11, 22, 0), calendar: calendar
        ))
        // Just before noon the day after the check-in: still open.
        XCTAssertTrue(EditWindow.isEditable(
            answer: a, now: date(2026, 1, 12, 11, 59), calendar: calendar
        ))
        // Noon the day after the check-in: locked.
        XCTAssertFalse(EditWindow.isEditable(
            answer: a, now: date(2026, 1, 12, 12, 0), calendar: calendar
        ))
    }

    func testPreviousDayAnswerLocksEvenIfAnswerDayStillWithinOldWindow() {
        // Edge case: an answer logged late — answerday=Wed, answeredAt=Fri
        // morning 10:00. Deadline noon Sat, not noon Thu.
        let a = answer(
            day: date(2026, 1, 10),
            answeredAt: date(2026, 1, 13, 10, 0)
        )
        XCTAssertTrue(EditWindow.isEditable(
            answer: a, now: date(2026, 1, 14, 11, 59), calendar: calendar
        ))
        XCTAssertFalse(EditWindow.isEditable(
            answer: a, now: date(2026, 1, 14, 12, 0), calendar: calendar
        ))
    }
}
