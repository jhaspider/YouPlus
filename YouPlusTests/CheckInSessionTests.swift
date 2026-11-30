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

    func testInitialStateHasCurrentCardAndZeroIndex() {
        let a = habit("A"), b = habit("B")
        let session = CheckInSession(cards: [a, b])
        XCTAssertEqual(session.index, 0)
        XCTAssertEqual(session.currentCard?.id, a.id)
        XCTAssertFalse(session.isComplete)
        XCTAssertEqual(session.answers.count, 0)
    }

    func testAnswerAdvancesIndexAndStoresAnswer() {
        let a = habit("A"), b = habit("B")
        var session = CheckInSession(cards: [a, b])
        session.answer(.did)
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.currentCard?.id, b.id)
        XCTAssertEqual(session.answers[a.id], .did)
    }

    func testCompleteAfterAnsweringAllCards() {
        let a = habit("A"), b = habit("B")
        var session = CheckInSession(cards: [a, b])
        session.answer(.did)
        session.answer(.missed)
        XCTAssertTrue(session.isComplete)
        XCTAssertNil(session.currentCard)
        XCTAssertEqual(session.didCount, 1)
    }

    func testUndoRestoresPreviousCardAndRemovesAnswer() {
        let a = habit("A"), b = habit("B")
        var session = CheckInSession(cards: [a, b])
        session.answer(.did)
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.answers[a.id], .did)

        session.undo()
        XCTAssertEqual(session.index, 0)
        XCTAssertEqual(session.currentCard?.id, a.id)
        XCTAssertNil(session.answers[a.id])
    }

    func testUndoFromStartIsNoOp() {
        var session = CheckInSession(cards: [habit("A")])
        session.undo()
        XCTAssertEqual(session.index, 0)
        XCTAssertEqual(session.answers.count, 0)
    }

    func testUndoAfterFinishReopensLastCard() {
        let a = habit("A"), b = habit("B")
        var session = CheckInSession(cards: [a, b])
        session.answer(.did)
        session.answer(.missed)
        XCTAssertTrue(session.isComplete)

        session.undo()
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.currentCard?.id, b.id)
        XCTAssertNil(session.answers[b.id])
        XCTAssertEqual(session.answers[a.id], .did)
    }

    func testEmptyCardsSessionIsAlreadyComplete() {
        let session = CheckInSession(cards: [])
        XCTAssertTrue(session.isComplete)
        XCTAssertNil(session.currentCard)
    }
}
