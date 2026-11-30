import SwiftUI
import SwiftData
#if canImport(UIKit)
import UIKit
#endif

/// Tonight's check-in. One card per habit still due. Swipe right for Did,
/// left for Missed; or tap the buttons. Each answer is written to SwiftData
/// the moment it's given, so closing midway keeps what's done so far.
/// SPEC §4 · design `08-check-in.dc.html`.
struct CheckInView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var session: CheckInSession
    @State private var dragX: CGFloat = 0
    @State private var exitOffsetX: CGFloat = 0
    @State private var topCardOpacity: Double = 1
    @State private var isAnswering = false
    @State private var showDone = false
    @State private var showChangeAnswer = false

    private let today: Date

    init(cards: [Habit], today: Date = .now) {
        _session = State(initialValue: CheckInSession(cards: cards))
        self.today = today
    }

    private let swipeThreshold: CGFloat = 100
    private let flyDistance: CGFloat = 520

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            if showDone {
                DayDoneView(
                    didCount: session.didCount,
                    total: session.cards.count,
                    onDone: {
                        NotificationCenter.default.post(name: .youPlusGoToProgress, object: nil)
                        dismiss()
                    },
                    onChangeAnswer: { showChangeAnswer = true }
                )
                .transition(.opacity)
            } else {
                main
            }
        }
        .animation(.easeInOut(duration: 0.2), value: showDone)
        .sheet(isPresented: $showChangeAnswer) {
            NavigationStack { ChangeAnswerView(day: today) }
        }
    }

    // MARK: - main layout

    @ViewBuilder
    private var main: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 20)
                .padding(.top, 8)
            cardArea
                .padding(.top, 36)
            undoButton
                .padding(.bottom, 12)
        }
    }

    // MARK: - top bar

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.textTertiary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close check-in")

            Spacer()
            progressDots
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
    }

    private var progressDots: some View {
        HStack(spacing: 6) {
            ForEach(Array(session.cards.enumerated()), id: \.offset) { idx, _ in
                Capsule()
                    .fill(dotColor(for: idx))
                    .frame(width: idx == session.index ? 20 : 8, height: 4)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Card \(min(session.index + 1, session.cards.count)) of \(session.cards.count)")
    }

    private func dotColor(for idx: Int) -> Color {
        if idx < session.index { return Color.did }
        if idx == session.index { return Color.textPrimary }
        return Color.track
    }

    // MARK: - card area

    private var cardArea: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                stack(in: geo.size)
                buttons
                    .padding(.bottom, 16)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .padding(.horizontal, 20)
    }

    @ViewBuilder
    private func stack(in size: CGSize) -> some View {
        let cardHeight = size.height - 64
        let cardWidth = size.width

        ZStack {
            if let third = card(at: session.index + 2) {
                CheckInCard(habit: third, dim: 0.45)
                    .frame(width: cardWidth, height: cardHeight)
                    .scaleEffect(0.86, anchor: .top)
                    .offset(y: -28)
                    .zIndex(0)
            }
            if let next = card(at: session.index + 1) {
                CheckInCard(habit: next, dim: 0.25)
                    .frame(width: cardWidth, height: cardHeight)
                    .scaleEffect(0.93, anchor: .top)
                    .offset(y: -14)
                    .zIndex(1)
            }
            if let top = card(at: session.index) {
                CheckInCard(habit: top, dim: 0)
                    .frame(width: cardWidth, height: cardHeight)
                    .offset(x: reduceMotion ? 0 : (dragX + exitOffsetX))
                    .rotationEffect(
                        .degrees(reduceMotion ? 0 : Double((dragX + exitOffsetX) / 24)),
                        anchor: .bottom
                    )
                    .opacity(topCardOpacity)
                    .gesture(dragGesture)
                    .zIndex(2)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(top.name). \(top.question)")
                    .accessibilityAction(named: "Did") { commit(.did) }
                    .accessibilityAction(named: "Missed") { commit(.missed) }
            }
        }
        .frame(width: cardWidth, height: cardHeight, alignment: .top)
    }

    private func card(at i: Int) -> Habit? {
        session.cards.indices.contains(i) ? session.cards[i] : nil
    }

    // MARK: - gesture

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { v in
                guard !isAnswering else { return }
                dragX = v.translation.width
            }
            .onEnded { v in
                guard !isAnswering else { return }
                let x = v.translation.width
                if x > swipeThreshold {
                    animateOut(.did)
                } else if x < -swipeThreshold {
                    animateOut(.missed)
                } else {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                        dragX = 0
                    }
                }
            }
    }

    // MARK: - buttons

    private var buttons: some View {
        HStack(spacing: 72) {
            Button {
                commit(.missed)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Color.missed)
                    .frame(width: 76, height: 76)
                    .background(Color.appBackground, in: Circle())
                    .overlay(Circle().stroke(Color.border, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Missed")
            .disabled(isAnswering || session.currentCard == nil)

            Button {
                commit(.did)
            } label: {
                Image(systemName: "checkmark")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Color.onDid)
                    .frame(width: 76, height: 76)
                    .background(Color.did, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Did")
            .disabled(isAnswering || session.currentCard == nil)
        }
    }

    // MARK: - undo

    private var undoButton: some View {
        Button("Undo") {
            undo()
        }
        .font(AppFont.body(14))
        .foregroundStyle(session.index > 0 ? Color.textTertiary : Color.clear)
        .frame(minHeight: 44)
        .disabled(session.index == 0 || isAnswering)
        .accessibilityHidden(session.index == 0)
    }

    // MARK: - commit (button tap or swipe)

    private func commit(_ value: AnswerValue) {
        guard !isAnswering, session.currentCard != nil else { return }
        animateOut(value)
    }

    private func animateOut(_ value: AnswerValue) {
        isAnswering = true
        playHaptic()
        let targetX: CGFloat = value == .did ? flyDistance : -flyDistance

        if reduceMotion {
            withAnimation(.easeOut(duration: 0.18)) {
                topCardOpacity = 0
            } completion: {
                finalize(value)
            }
        } else {
            withAnimation(.easeOut(duration: 0.28)) {
                exitOffsetX = targetX - dragX
                topCardOpacity = 0
            } completion: {
                finalize(value)
            }
        }
    }

    private func finalize(_ value: AnswerValue) {
        guard let card = session.currentCard else {
            isAnswering = false
            return
        }
        persist(habitId: card.id, value: value)
        var next = session
        next.answer(value)
        // Jump the top card back to centre *without* animation so the newly
        // revealed card appears in place (not sliding in from off-screen).
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) {
            session = next
            dragX = 0
            exitOffsetX = 0
            topCardOpacity = 1
        }
        isAnswering = false
        if session.isComplete {
            showDone = true
        }
    }

    private func undo() {
        guard session.index > 0, !isAnswering else { return }
        let toClear = session.cards[session.index - 1].id
        removePersisted(habitId: toClear)
        var next = session
        next.undo()
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) {
            session = next
            dragX = 0
            exitOffsetX = 0
            topCardOpacity = 1
        }
        playHaptic()
    }

    // MARK: - persistence

    private func persist(habitId: UUID, value: AnswerValue) {
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: today)
        if let existing = fetchAnswer(habitId: habitId, dayStart: dayStart) {
            existing.value = value
            existing.editedAt = .now
        } else {
            modelContext.insert(Answer(habitId: habitId, day: dayStart, value: value))
        }
        try? modelContext.save()
    }

    private func removePersisted(habitId: UUID) {
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: today)
        if let existing = fetchAnswer(habitId: habitId, dayStart: dayStart) {
            modelContext.delete(existing)
            try? modelContext.save()
        }
    }

    private func fetchAnswer(habitId: UUID, dayStart: Date) -> Answer? {
        var descriptor = FetchDescriptor<Answer>(
            predicate: #Predicate { $0.habitId == habitId && $0.day == dayStart }
        )
        descriptor.fetchLimit = 1
        return (try? modelContext.fetch(descriptor))?.first
    }

    // MARK: - haptic

    private func playHaptic() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }
}

#if DEBUG
#Preview("Dark") {
    CheckInView(cards: [PreviewData.walk, PreviewData.readWeekdays, PreviewData.monthly])
        .modelContainer(PreviewData.container(prefill: false))
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    CheckInView(cards: [PreviewData.walk, PreviewData.readWeekdays, PreviewData.monthly])
        .modelContainer(PreviewData.container(prefill: false))
        .preferredColorScheme(.light)
}

#Preview("One card · Dark") {
    CheckInView(cards: [PreviewData.walk])
        .modelContainer(PreviewData.container(prefill: false))
        .preferredColorScheme(.dark)
}
#endif
