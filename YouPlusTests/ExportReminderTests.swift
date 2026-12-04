import XCTest
@testable import YouPlus

final class ExportReminderTests: XCTestCase {

    private func date(_ y: Int, _ m: Int, _ d: Int, _ hh: Int = 12, _ mm: Int = 0) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal.date(from: DateComponents(year: y, month: m, day: d, hour: hh, minute: mm))!
    }

    private var utcCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal
    }

    private func answer(day: Date, answeredAt: Date, editedAt: Date? = nil) -> Answer {
        Answer(
            habitId: UUID(),
            day: day,
            value: .did,
            answeredAt: answeredAt,
            editedAt: editedAt
        )
    }

    // MARK: - shouldShowReminder

    func testNoAnswersNoReminder() {
        XCTAssertFalse(ExportReminder.shouldShowReminder(
            answers: [],
            lastExportedAt: nil,
            now: date(2026, 11, 29)
        ))
    }

    func testFreshAnswersNoReminderWhenNeverExported() {
        let now = date(2026, 11, 29)
        let answers = [
            answer(day: date(2026, 11, 28), answeredAt: date(2026, 11, 28, 21))
        ]
        XCTAssertFalse(ExportReminder.shouldShowReminder(
            answers: answers,
            lastExportedAt: nil,
            now: now
        ))
    }

    func testOldAnswersTriggerReminderWhenNeverExported() {
        let now = date(2026, 11, 29)
        let answers = [
            answer(day: date(2026, 11, 20), answeredAt: date(2026, 11, 20, 21))
        ]
        XCTAssertTrue(ExportReminder.shouldShowReminder(
            answers: answers,
            lastExportedAt: nil,
            now: now
        ))
    }

    func testRecentExportSuppressesReminder() {
        let now = date(2026, 11, 29)
        let answers = [
            answer(day: date(2026, 11, 20), answeredAt: date(2026, 11, 20, 21))
        ]
        // Exported after the answer: nothing is waiting.
        XCTAssertFalse(ExportReminder.shouldShowReminder(
            answers: answers,
            lastExportedAt: date(2026, 11, 28, 9),
            now: now
        ))
    }

    func testAnswerAfterExportOlderThan7DaysTriggersReminder() {
        let now = date(2026, 11, 29)
        let answers = [
            // Exported before the answer. Answer is 8 days old.
            answer(day: date(2026, 11, 21), answeredAt: date(2026, 11, 21, 21))
        ]
        XCTAssertTrue(ExportReminder.shouldShowReminder(
            answers: answers,
            lastExportedAt: date(2026, 11, 20, 9),
            now: now
        ))
    }

    func testAnswerAfterExportLessThan7DaysOldNoReminder() {
        let now = date(2026, 11, 29)
        let answers = [
            answer(day: date(2026, 11, 26), answeredAt: date(2026, 11, 26, 21))
        ]
        XCTAssertFalse(ExportReminder.shouldShowReminder(
            answers: answers,
            lastExportedAt: date(2026, 11, 20, 9),
            now: now
        ))
    }

    func testEditedAnswerActsAsWaitingActivity() {
        let now = date(2026, 11, 29)
        let answers = [
            // Answered before the last export (so by answeredAt it would be
            // "safely exported") but edited afterwards — the edit is waiting.
            answer(
                day: date(2026, 11, 10),
                answeredAt: date(2026, 11, 10, 21),
                editedAt: date(2026, 11, 20, 9)
            )
        ]
        XCTAssertTrue(ExportReminder.shouldShowReminder(
            answers: answers,
            lastExportedAt: date(2026, 11, 15, 9),
            now: now
        ))
    }

    // MARK: - unexportedDayCount

    func testUnexportedDayCountCountsDistinctDays() {
        let answers = [
            answer(day: date(2026, 11, 20), answeredAt: date(2026, 11, 20, 21)),
            answer(day: date(2026, 11, 20), answeredAt: date(2026, 11, 20, 21, 1)),
            answer(day: date(2026, 11, 21), answeredAt: date(2026, 11, 21, 21)),
            answer(day: date(2026, 11, 22), answeredAt: date(2026, 11, 22, 21))
        ]
        XCTAssertEqual(
            ExportReminder.unexportedDayCount(
                answers: answers,
                lastExportedAt: nil,
                calendar: utcCalendar
            ),
            3
        )
    }

    func testUnexportedDayCountIgnoresAnswersBeforeLastExport() {
        let answers = [
            answer(day: date(2026, 11, 10), answeredAt: date(2026, 11, 10, 21)),
            answer(day: date(2026, 11, 20), answeredAt: date(2026, 11, 20, 21))
        ]
        XCTAssertEqual(
            ExportReminder.unexportedDayCount(
                answers: answers,
                lastExportedAt: date(2026, 11, 15),
                calendar: utcCalendar
            ),
            1
        )
    }

    // MARK: - reminderLine

    func testReminderLinePluralisesCorrectly() {
        XCTAssertEqual(ExportReminder.reminderLine(dayCount: 1), "1 night waiting to export.")
        XCTAssertEqual(ExportReminder.reminderLine(dayCount: 3), "3 nights waiting to export.")
    }
}
