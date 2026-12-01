import Foundation

/// In-progress check-in state. Holds a fixed snapshot of tonight's cards
/// and tracks the index plus the answers given this session. Pure and
/// value-typed so the view's @State drives it, and the view separately
/// writes each answer to SwiftData the moment it's given.
struct CheckInSession: Equatable {
    let cards: [Habit]
    private(set) var index: Int
    private(set) var answers: [UUID: AnswerValue]

    init(cards: [Habit]) {
        self.cards = cards
        self.index = 0
        self.answers = [:]
    }

    var currentCard: Habit? {
        cards.indices.contains(index) ? cards[index] : nil
    }

    /// The card drawn behind the current one, Tinder-style. Nil on the last card.
    var nextCard: Habit? {
        let nextIndex = index + 1
        return cards.indices.contains(nextIndex) ? cards[nextIndex] : nil
    }

    var isComplete: Bool { index >= cards.count }

    var didCount: Int { answers.values.filter { $0 == .did }.count }

    static func == (lhs: CheckInSession, rhs: CheckInSession) -> Bool {
        lhs.index == rhs.index
            && lhs.cards.map(\.id) == rhs.cards.map(\.id)
            && lhs.answers == rhs.answers
    }

    mutating func answer(_ value: AnswerValue) {
        guard let card = currentCard else { return }
        answers[card.id] = value
        index += 1
    }

    mutating func undo() {
        guard index > 0 else { return }
        index -= 1
        answers.removeValue(forKey: cards[index].id)
    }
}
