import SwiftUI
import SwiftData

struct TodayView: View {
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query(sort: \Answer.day) private var answers: [Answer]
    @Query private var settingsList: [AppSettings]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scrollY: CGFloat = 0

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
        let lastExportedAt = settingsList.first?.lastExportedAt
        let showsExportReminder = ExportReminder.shouldShowReminder(
            answers: answers,
            lastExportedAt: lastExportedAt,
            now: now
        )
        let countLine: String = {
            if showsExportReminder {
                let count = ExportReminder.unexportedDayCount(
                    answers: answers,
                    lastExportedAt: lastExportedAt,
                    calendar: calendar
                )
                return ExportReminder.reminderLine(dayCount: count)
            }
            return "\(TodayFilter.countPhrase(dueHabits.count)) to keep in mind today."
        }()

        ZStack {
            Color.appBackground.ignoresSafeArea()
            VStack(spacing: 0) {
                TodayHeader(
                    date: now,
                    countLine: countLine,
                    dayNumber: dayNumber,
                    miniOpacity: miniBadgeOpacity,
                    miniScale: miniBadgeScale,
                    countLineIsWarning: showsExportReminder,
                    showsTestBadge: DevTools.isTestModeOn
                )
                .padding(.horizontal, Spacing.screenSide)
                .padding(.top, Spacing.screenTop)

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        TrailScene(weekPosition: weekPos, dayNumber: dayNumber)
                            .frame(height: 230)
                            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))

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
                        // Clear the pill + tab bar so the last card isn't
                        // hidden behind the floating accessory.
                        .padding(.bottom, 140)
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
    }

    // MARK: - scroll-driven state

    /// Mini Day badge fades/scales in as the trail scene leaves the top.
    /// Appearing starts around 110pt of scroll and finishes at 230pt — the
    /// scene's own height, per SPEC "fully visible once the scene is gone".
    private var miniBadgeOpacity: Double {
        guard !reduceMotion else { return scrollY > 110 ? 1 : 0 }
        return max(0.0, min(1.0, (Double(scrollY) - 110.0) / 120.0))
    }

    private var miniBadgeScale: Double {
        0.6 + 0.4 * miniBadgeOpacity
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
