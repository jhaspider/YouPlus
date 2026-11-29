import SwiftUI
import SwiftData

struct TodayView: View {
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query(sort: \Answer.day) private var answers: [Answer]
    @Query private var settingsList: [AppSettings]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scrollY: CGFloat = 0

    private var checkInTime: Int {
        settingsList.first?.checkInTime ?? (21 * 60 + 30)
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            content(now: context.date)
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
                    miniScale: miniBadgeScale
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
            CheckInPillView(state: pillState, checkInTime: checkInTime)
                .padding(.horizontal, Spacing.screenSide)
                .padding(.top, 12)
                .padding(.bottom, 4)
        }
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
