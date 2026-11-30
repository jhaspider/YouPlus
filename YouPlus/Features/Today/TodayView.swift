import SwiftUI
import SwiftData

struct TodayView: View {
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query(sort: \Answer.day) private var answers: [Answer]
    @Query private var settingsList: [AppSettings]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scrollY: CGFloat = 0
    @State private var showingCheckIn = false
    @State private var showingLateCheckIn = false
    @State private var lateCards: [Habit] = []
    @State private var lateDay: Date = .now
    @State private var autoOpenChecked = false

    private var checkInTime: Int {
        settingsList.first?.checkInTime ?? (21 * 60 + 30)
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            content(now: context.date)
        }
        .fullScreenCover(isPresented: $showingCheckIn) {
            let cards = TonightPlan.cards(habits: habits, answers: answers)
            CheckInView(cards: cards)
        }
        .fullScreenCover(isPresented: $showingLateCheckIn) {
            CheckInView(cards: lateCards, today: lateDay)
        }
        .onReceive(NotificationCenter.default.publisher(for: .youPlusCheckinTapped)) { _ in
            openCheckIn()
        }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        let calendar = Calendar.current
        let dueHabits = TodayFilter.habitsDueToday(habits, on: now, calendar: calendar)
        let dayNumber = DayProgress.dayNumber(answers: answers, today: now, calendar: calendar)
        let weekPos = DayProgress.weekPosition(answers: answers, today: now, calendar: calendar)
        let answeredToday = countAnsweredToday(now: now, calendar: calendar)
        let minutesNow = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        let pillState = CheckInPill.state(
            dueCount: dueHabits.count,
            answeredToday: answeredToday,
            minutesNow: minutesNow,
            checkInTime: checkInTime
        )

        ZStack {
            Color.appBackground.ignoresSafeArea()
            VStack(spacing: 0) {
                TodayHeader(
                    date: now,
                    countLine: "\(TodayFilter.countPhrase(dueHabits.count)) to keep in mind today.",
                    dayNumber: dayNumber,
                    miniOpacity: miniBadgeOpacity,
                    miniScale: miniBadgeScale,
                    showsTestBadge: DevTools.isTestModeOn
                )
                .padding(.horizontal, Spacing.screenSide)
                .padding(.top, 64)

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        TrailScene(weekPosition: weekPos, dayNumber: dayNumber)
                            .frame(height: 230)
                            .clipShape(RoundedRectangle(cornerRadius: 26 + collapseProgress * 90, style: .continuous))
                            .scaleEffect(1 - 0.76 * collapseProgress, anchor: .topTrailing)
                            .opacity(trailOpacity)

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Today")
                                .font(AppFont.body(13, weight: .semibold))
                                .foregroundStyle(Color.textSecondary)
                            if dueHabits.isEmpty {
                                Text("Nothing due today.")
                                    .font(.bodyText)
                                    .foregroundStyle(Color.textTertiary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            } else {
                                ForEach(dueHabits) { habit in
                                    ReminderCard(habit: habit)
                                }
                            }
                        }
                        .padding(.bottom, 24)
                    }
                    .padding(.horizontal, Spacing.screenSide)
                    .padding(.top, 20)
                }
                .onScrollGeometryChange(for: CGFloat.self) { geo in
                    geo.contentOffset.y
                } action: { _, new in
                    scrollY = reduceMotion ? 0 : max(0, new)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            pill(state: pillState)
                .padding(.horizontal, Spacing.screenSide)
                .padding(.top, 12)
                .padding(.bottom, 4)
        }
        .task {
            guard !autoOpenChecked else { return }
            autoOpenChecked = true
            if checkLateCheckIn(now: now) { return }
            if case .open = pillState { showingCheckIn = true }
        }
    }

    /// If the app opens before noon and yesterday has unanswered habits, show
    /// the "Answer last night" flow before Today. SPEC §3 "Late check-in".
    /// Returns true if we opened the sheet, so the caller can skip the normal
    /// "auto-open today" path.
    private func checkLateCheckIn(now: Date) -> Bool {
        let calendar = Calendar.current
        guard EditWindow.isBeforeNoonToday(now: now, calendar: calendar) else { return false }
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now)) else {
            return false
        }
        let cards = TonightPlan.cards(habits: habits, answers: answers, today: yesterday, calendar: calendar)
        guard !cards.isEmpty else { return false }
        lateDay = yesterday
        lateCards = cards
        showingLateCheckIn = true
        return true
    }

    @ViewBuilder
    private func pill(state: CheckInPill.State) -> some View {
        let effectiveState = pillStateHonouringTestMode(state)
        if isPillTappable(effectiveState) {
            Button { openCheckIn() } label: {
                CheckInPillView(
                    state: effectiveState,
                    checkInTime: checkInTime,
                    labelOverride: DevTools.isTestModeOn && !isDoneOrNothingDue(state)
                        ? "Test mode · check-in open"
                        : nil
                )
            }
            .buttonStyle(.plain)
        } else {
            CheckInPillView(state: effectiveState, checkInTime: checkInTime)
        }
    }

    /// In Test mode, pretend the pill is `.open` whenever it would otherwise
    /// be `.before`. Nothing-due and done pass through untouched.
    private func pillStateHonouringTestMode(_ state: CheckInPill.State) -> CheckInPill.State {
        guard DevTools.isTestModeOn else { return state }
        switch state {
        case .before: return .open
        default: return state
        }
    }

    private func isDoneOrNothingDue(_ state: CheckInPill.State) -> Bool {
        switch state {
        case .nothingDue, .done: return true
        default: return false
        }
    }

    private func isPillTappable(_ state: CheckInPill.State) -> Bool {
        switch state {
        case .open: return true
        case .before, .nothingDue, .done: return false
        }
    }

    private func openCheckIn() {
        let cards = TonightPlan.cards(habits: habits, answers: answers)
        guard !cards.isEmpty else { return }
        showingCheckIn = true
    }

    // MARK: - scroll-driven state

    private var collapseProgress: Double {
        reduceMotion ? 0 : min(1.0, Double(scrollY) / 200.0)
    }

    private var trailOpacity: Double {
        let p = collapseProgress
        return max(0.0, 1.0 - max(0.0, (p - 0.55) / 0.45))
    }

    private var miniBadgeOpacity: Double {
        max(0.0, min(1.0, (collapseProgress - 0.5) / 0.5))
    }

    private var miniBadgeScale: Double {
        0.6 + 0.4 * miniBadgeOpacity
    }

    private func countAnsweredToday(now: Date, calendar: Calendar) -> Int {
        let todayStart = calendar.startOfDay(for: now)
        return answers.filter { calendar.startOfDay(for: $0.day) == todayStart }.count
    }
}

#if DEBUG
#Preview("Day 12 · Dark") {
    TodayView()
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.dark)
}

#Preview("Day 12 · Light") {
    TodayView()
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.light)
}

#Preview("Empty / Day 1 · Dark") {
    TodayView()
        .modelContainer(PreviewData.container(prefill: false))
        .preferredColorScheme(.dark)
}
#endif
