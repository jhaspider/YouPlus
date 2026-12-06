import SwiftUI
import SwiftData
#if canImport(UIKit)
import UIKit
#endif

/// SPEC §4 "Check-in" · design `08-check-in.dc.html`.
/// A full-bleed card in the habit's colour, Tinder-style: the next card sits
/// behind it at 92 % size and half opacity, growing to full size as you drag.
/// Swipe left for Missed, right for Did; or tap the pills below. Each answer
/// saves immediately so closing midway keeps what's done.
struct CheckInView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Habit.sortOrder) private var allHabits: [Habit]
    @Query private var allAnswers: [Answer]

    @State private var session: CheckInSession
    @State private var dragX: CGFloat = 0
    @State private var exitOffsetX: CGFloat = 0
    @State private var cardOpacity: Double = 1
    @State private var isAnswering = false
    @State private var showDone = false
    @State private var showChangeAnswer = false
    @State private var roastReply: RoastReply?

    /// The calendar day the "Change an answer" sheet edits when opened from
    /// Day done. Defaults to today (the sameDay cards' target); previousDay
    /// cards persist to their own `day`, independent of this value.
    private let today: Date

    init(cards: [TonightCard], today: Date = .now) {
        _session = State(initialValue: CheckInSession(cards: cards))
        self.today = today
    }

    private let swipeThreshold: CGFloat = 110
    private let flyDistance: CGFloat = 520

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            if showDone {
                DayDoneView(
                    didCount: session.didCount,
                    total: session.cards.count,
                    reply: roastReply,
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

    // MARK: - layout

    @ViewBuilder
    private var main: some View {
        VStack(spacing: 0) {
            cardLayer
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // Let the card extend behind the status bar / Dynamic Island
                // and over to the device edges — SPEC §4 "no margins at the
                // top or sides". The content inside keeps its own top inset.
                .ignoresSafeArea(edges: [.top, .horizontal])
            buttons
                .padding(.horizontal, 20)
                .padding(.top, 20)
            hint
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 24)
        }
    }

    @ViewBuilder
    private var cardLayer: some View {
        if let current = session.currentCard {
            ZStack {
                if let next = session.nextCard {
                    BehindCheckInCard(habit: next.habit)
                        .scaleEffect(reduceMotion ? 0.92 : behindScale)
                        .opacity(reduceMotion ? 0.5 : behindOpacity)
                        .allowsHitTesting(false)
                }

                CheckInCard(
                    habit: current.habit,
                    aboutLastNightLabel: current.aboutLastNight ? aboutLastNightLabel(for: current.day) : nil,
                    position: session.index + 1,
                    total: session.cards.count,
                    progress: Double(session.index) / Double(max(session.cards.count, 1)),
                    canUndo: session.index > 0,
                    dragX: reduceMotion ? 0 : dragX,
                    onClose: { dismiss() },
                    onUndo: { undo() }
                )
                .offset(x: reduceMotion ? 0 : (dragX + exitOffsetX))
                .rotationEffect(
                    .degrees(reduceMotion ? 0 : Double((dragX + exitOffsetX) / 22)),
                    anchor: .bottom
                )
                .shadow(
                    color: Color.black.opacity(isCardLifted ? 0.45 : 0),
                    radius: isCardLifted ? 24 : 0,
                    x: 0, y: isCardLifted ? 18 : 0
                )
                .animation(.easeOut(duration: 0.2), value: isCardLifted)
                .opacity(cardOpacity)
                .gesture(dragGesture)
            }
        }
    }

    // Behind-card interpolation per SPEC §4 "next card behind": 0.92 → 1.0
    // scale and 0.5 → 1.0 opacity over the ±swipeThreshold drag range.
    private var dragFraction: Double {
        min(1, abs(Double(dragX)) / Double(swipeThreshold))
    }

    private var behindScale: Double {
        0.92 + 0.08 * dragFraction
    }

    private var behindOpacity: Double {
        0.5 + 0.5 * dragFraction
    }

    /// Soft shadow only while the top card is being dragged or flying off.
    private var isCardLifted: Bool {
        dragX != 0 || isAnswering
    }

    // MARK: - buttons

    private var buttons: some View {
        HStack(spacing: 12) {
            Button {
                commit(.missed)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.missed)
                    Text("Missed")
                        .font(AppFont.body(17, weight: .semibold))
                        .foregroundStyle(Color.textPrimary)
                }
                .frame(maxWidth: .infinity, minHeight: 58)
                .overlay(Capsule().stroke(Color.border, lineWidth: 1.5))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(isAnswering || session.currentCard == nil)
            .accessibilityLabel("Missed")

            Button {
                commit(.did)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.onDid)
                    Text("Did")
                        .font(AppFont.body(17, weight: .semibold))
                        .foregroundStyle(Color.onDid)
                }
                .frame(maxWidth: .infinity, minHeight: 58)
                .background(Color.did, in: Capsule())
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(isAnswering || session.currentCard == nil)
            .accessibilityLabel("Did")
        }
    }

    private var hint: some View {
        Text("or swipe the card: right for Did, left for Missed")
            .font(.tag)
            .foregroundStyle(Color.textTertiary)
            .frame(maxWidth: .infinity, alignment: .center)
    }

    // MARK: - gesture

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 10)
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

    // MARK: - commit / animation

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
                cardOpacity = 0
            } completion: {
                finalize(value)
            }
        } else {
            withAnimation(.easeOut(duration: 0.28)) {
                exitOffsetX = targetX - dragX
                cardOpacity = 0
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
        persist(habitId: card.habit.id, day: card.day, value: value)
        var next = session
        next.answer(value)
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) {
            session = next
            dragX = 0
            exitOffsetX = 0
            cardOpacity = 1
        }
        isAnswering = false
        if session.isComplete {
            showDone = true
            kickOffRoastWriter()
        }
    }

    /// SPEC §8: one request right after each check-in. The app is in the
    /// foreground here so we get a 4-second window; built-in fallbacks
    /// cover any failure path.
    private func kickOffRoastWriter() {
        let didCount = session.didCount
        let total = session.cards.count
        Task { @MainActor in
            let reply = await RoastWriter.afterCheckIn(
                habits: allHabits,
                answers: allAnswers,
                tonightDid: didCount,
                tonightDue: total,
                context: modelContext
            )
            self.roastReply = reply
        }
    }

    private func undo() {
        guard session.index > 0, !isAnswering else { return }
        let previous = session.cards[session.index - 1]
        removePersisted(habitId: previous.habit.id, day: previous.day)
        var next = session
        next.undo()
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) {
            session = next
            dragX = 0
            exitOffsetX = 0
            cardOpacity = 1
        }
        playHaptic()
    }

    // MARK: - persistence

    private func persist(habitId: UUID, day: Date, value: AnswerValue) {
        let dayStart = Calendar.current.startOfDay(for: day)
        if let existing = fetchAnswer(habitId: habitId, dayStart: dayStart) {
            existing.value = value
            existing.editedAt = .now
        } else {
            modelContext.insert(Answer(habitId: habitId, day: dayStart, value: value))
        }
        try? modelContext.save()
    }

    private func removePersisted(habitId: UUID, day: Date) {
        let dayStart = Calendar.current.startOfDay(for: day)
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

    // MARK: - about-last-night chip label

    /// "About last night · Thu 26 Nov" for a previous-day card whose answer
    /// is being saved for `day`.
    private func aboutLastNightLabel(for day: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEE d MMM"
        return "About last night · \(formatter.string(from: day))"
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
    CheckInView(cards: PreviewData.sampleTonightCards())
        .modelContainer(PreviewData.container(prefill: false))
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    CheckInView(cards: PreviewData.sampleTonightCards())
        .modelContainer(PreviewData.container(prefill: false))
        .preferredColorScheme(.light)
}

#Preview("One card · Dark") {
    CheckInView(cards: PreviewData.sampleTonightCards(sameDayOnly: true))
        .modelContainer(PreviewData.container(prefill: false))
        .preferredColorScheme(.dark)
}
#endif
