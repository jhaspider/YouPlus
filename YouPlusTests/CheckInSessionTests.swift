import XCTest
@testable import YouPlus

@MainActor
final class CheckInSessionTests: XCTestCase {

    private func habit(_ name: String) -> Habit {
        Habit(
            name: name,
            icon: "star",
            color: .teal,
            benefit: nil,
            question: "?",
            schedule: .daily,
            time: nil,
            createdAt: Date(timeIntervalSinceReferenceDate: 0),
            pausedAt: nil,
            sortOrder: 0
        )
    }

    private func card(_ name: String, day: Date = Date(timeIntervalSinceReferenceDate: 0), aboutLastNight: Bool = false) -> TonightCard {
        TonightCard(habit: habit(name), day: day, aboutLastNight: aboutLastNight)
    }

    func testInitialStateHasCurrentCardAndZeroIndex() {
        let a = card("A"), b = card("B")
        let session = CheckInSession(cards: [a, b])
        XCTAssertEqual(session.index, 0)
        XCTAssertEqual(session.currentCard?.habit.id, a.habit.id)
        XCTAssertFalse(session.isComplete)
        XCTAssertEqual(session.answers.count, 0)
    }

    func testAnswerAdvancesIndexAndStoresAnswer() {
        let a = card("A"), b = card("B")
        var session = CheckInSession(cards: [a, b])
        session.answer(.did)
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.currentCard?.habit.id, b.habit.id)
        XCTAssertEqual(session.answers[a.habit.id], .did)
    }

    func testCompleteAfterAnsweringAllCards() {
        let a = card("A"), b = card("B")
        var session = CheckInSession(cards: [a, b])
        session.answer(.did)
        session.answer(.missed)
        XCTAssertTrue(session.isComplete)
        XCTAssertNil(session.currentCard)
        XCTAssertEqual(session.didCount, 1)
    }

    func testUndoRestoresPreviousCardAndRemovesAnswer() {
        let a = card("A"), b = card("B")
        var session = CheckInSession(cards: [a, b])
        session.answer(.did)
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.answers[a.habit.id], .did)

        session.undo()
        XCTAssertEqual(session.index, 0)
        XCTAssertEqual(session.currentCard?.habit.id, a.habit.id)
        XCTAssertNil(session.answers[a.habit.id])
    }

    func testUndoFromStartIsNoOp() {
        var session = CheckInSession(cards: [card("A")])
        session.undo()
        XCTAssertEqual(session.index, 0)
        XCTAssertEqual(session.answers.count, 0)
    }

    func testUndoAfterFinishReopensLastCard() {
        let a = card("A"), b = card("B")
        var session = CheckInSession(cards: [a, b])
        session.answer(.did)
        session.answer(.missed)
        XCTAssertTrue(session.isComplete)

        session.undo()
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.currentCard?.habit.id, b.habit.id)
        XCTAssertNil(session.answers[b.habit.id])
        XCTAssertEqual(session.answers[a.habit.id], .did)
    }

    func testEmptyCardsSessionIsAlreadyComplete() {
        let session = CheckInSession(cards: [])
        XCTAssertTrue(session.isComplete)
        XCTAssertNil(session.currentCard)
    }

    func testPreviousDayCardCarriesYesterdayAndAboutLastNight() {
        let yesterday = Date(timeIntervalSinceReferenceDate: 1_000)
        let c = card("Sleep", day: yesterday, aboutLastNight: true)
        let session = CheckInSession(cards: [c])
        XCTAssertEqual(session.currentCard?.day, yesterday)
        XCTAssertEqual(session.currentCard?.aboutLastNight, true)
    }
}
