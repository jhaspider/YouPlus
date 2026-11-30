import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settingsList: [AppSettings]
    @State private var selectedTab: Tab = .habits

    enum Tab: Hashable { case today, progress, habits }

    var body: some View {
        TabView(selection: $selectedTab) {
            TodayView()
                .tabItem { Label("Today", systemImage: "sun.max") }
                .tag(Tab.today)

            ProgressTabView()
                .tabItem { Label("Progress", systemImage: "chart.line.uptrend.xyaxis") }
                .tag(Tab.progress)

            HabitsView()
                .tabItem { Label("Habits", systemImage: "list.bullet") }
                .tag(Tab.habits)
        }
        .tint(Color.textPrimary)
        .preferredColorScheme(preferredScheme)
        .task {
            InitialHabits.seedIfNeeded(into: modelContext)
            await ReminderCoordinator.rescheduleFromContext(modelContext)
        }
        .onReceive(NotificationCenter.default.publisher(for: .youPlusCheckinTapped)) { _ in
            selectedTab = .today
        }
        .onReceive(NotificationCenter.default.publisher(for: .youPlusGoToProgress)) { _ in
            selectedTab = .progress
        }
    }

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
