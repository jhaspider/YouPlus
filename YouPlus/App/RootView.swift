import SwiftUI
import SwiftData

/// The three-tab shell. iOS 26 TabView: tabs minimise on scroll and the
/// check-in pill lives in `.tabViewBottomAccessory` so it's visible on
/// every tab (SPEC §4 "Tab bar" and "Check-in pill").
struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query(sort: \Answer.day) private var answers: [Answer]
    @Query private var settingsList: [AppSettings]
    @State private var selectedTab: TabKind = .today
    @State private var showingCheckIn = false
    @State private var showingLateCheckIn = false
    @State private var lateCards: [TonightCard] = []
    @State private var lateDay: Date = .now
    @State private var autoOpenChecked = false

    enum TabKind: Hashable { case today, progress, habits }

    private var checkInTime: Int {
        settingsList.first?.checkInTime ?? (21 * 60 + 30)
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Today", systemImage: "sun.max", value: TabKind.today) {
                TodayView()
            }
            Tab("Progress", systemImage: "chart.line.uptrend.xyaxis", value: TabKind.progress) {
                ProgressTabView()
            }
            Tab("Habits", systemImage: "list.bullet", value: TabKind.habits) {
                HabitsView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory {
            CheckInPillAccessory(onOpen: openCheckIn)
        }
        .tint(Color.textPrimary)
        .preferredColorScheme(preferredScheme)
        .fullScreenCover(isPresented: $showingCheckIn) {
            CheckInView(cards: TonightPlan.cards(habits: habits, answers: answers))
        }
        .fullScreenCover(isPresented: $showingLateCheckIn) {
            CheckInView(cards: lateCards, today: lateDay)
        }
        .task {
            InitialHabits.seedIfNeeded(into: modelContext)
            await ReminderCoordinator.rescheduleFromContext(modelContext)
            runAutoOpenChecks()
        }
        .onReceive(NotificationCenter.default.publisher(for: .youPlusCheckinTapped)) { _ in
            selectedTab = .today
            openCheckIn()
        }
        .onReceive(NotificationCenter.default.publisher(for: .youPlusGoToProgress)) { _ in
            selectedTab = .progress
        }
    }

    // MARK: - launch-time flows

    private func runAutoOpenChecks() {
        guard !autoOpenChecked else { return }
        autoOpenChecked = true
        // SPEC §3 "App launch": open on Today when a habit exists, otherwise Habits.
        if habits.isEmpty { selectedTab = .habits }
        if presentLateCheckInIfNeeded() { return }
        presentAutoOpenCheckInIfNeeded()
    }

    private func presentLateCheckInIfNeeded() -> Bool {
        let calendar = Calendar.current
        let now = Date.now
        guard EditWindow.isBeforeNoonToday(now: now, calendar: calendar) else { return false }
        guard let yesterday = calendar.date(
            byAdding: .day, value: -1, to: calendar.startOfDay(for: now)
        ) else { return false }
        let cards = TonightPlan.cards(
            habits: habits, answers: answers, today: yesterday, calendar: calendar
        )
        guard !cards.isEmpty else { return false }
        lateDay = yesterday
        lateCards = cards
        showingLateCheckIn = true
        selectedTab = .today
        return true
    }

    private func presentAutoOpenCheckInIfNeeded() {
        let calendar = Calendar.current
        let now = Date.now
        let minutesNow = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        let dueCount = TodayFilter.habitsDueToday(habits, on: now, calendar: calendar).count
        let answeredToday = answers.filter {
            calendar.startOfDay(for: $0.day) == calendar.startOfDay(for: now)
        }.count
        let state = CheckInPill.state(
            dueCount: dueCount, answeredToday: answeredToday,
            minutesNow: minutesNow, checkInTime: checkInTime
        )
        if case .open = state {
            selectedTab = .today
            openCheckIn()
        }
    }

    private func openCheckIn() {
        let cards = TonightPlan.cards(habits: habits, answers: answers)
        guard !cards.isEmpty else { return }
        showingCheckIn = true
    }

    // MARK: - appearance

    private var preferredScheme: ColorScheme? {
        guard let s = settingsList.first else { return nil }
        switch s.appearance {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        case .auto:
            let minutesNow = Calendar.current.component(.hour, from: .now) * 60
                + Calendar.current.component(.minute, from: .now)
            return minutesNow < s.checkInTime ? .light : .dark
        }
    }
}

#if DEBUG
#Preview("Light with habits") {
    RootView()
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.light)
}

#Preview("Dark with habits") {
    RootView()
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.dark)
}

#Preview("Empty") {
    RootView()
        .modelContainer(PreviewData.container(prefill: false))
}
#endif
