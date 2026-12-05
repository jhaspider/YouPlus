import SwiftUI
import SwiftData

/// SPEC §4 "Progress" · designs `13-progress.dc.html` + `L-progress-light.dc.html`.
///
/// Title and 7D / 30D / 90D switch at the top, then the big consistency %
/// with its change vs the previous window and the "last N days" subhead, the
/// line chart over the window, and a "By habit" list of 14-day blocks with
/// outcome lines. On day one (no answers at all), the Day-1 state replaces
/// everything below the title.
struct ProgressTabView: View {
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query(sort: \Answer.day) private var answers: [Answer]
    @State private var window: ProgressWindow = .thirtyDays

    var body: some View {
        // Live tick so the % and chart re-settle across midnight and around
        // check-in time without the user manually refreshing.
        TimelineView(.periodic(from: .now, by: 60)) { context in
            content(now: context.date)
        }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        let calendar = Calendar.current
        let activeHabits = habits
        let hasAnyAnswer = !answers.isEmpty

        ZStack {
            Color.appBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header(showsRange: hasAnyAnswer)

                    if hasAnyAnswer {
                        populated(
                            now: now, calendar: calendar, activeHabits: activeHabits
                        )
                    } else {
                        ProgressEmptyView()
                            .padding(.top, 16)
                    }
                }
                .padding(.horizontal, Spacing.screenSide)
                .padding(.top, Spacing.screenTop)
                // Clear the floating pill + tab bar so the last habit row
                // isn't hidden behind the accessory.
                .padding(.bottom, 140)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - header (title + range)

    @ViewBuilder
    private func header(showsRange: Bool) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Progress")
                .font(.screenTitle)
                .foregroundStyle(Color.textPrimary)
            Spacer()
            if showsRange {
                RangePicker(selection: $window)
            }
        }
    }

    // MARK: - populated

    @ViewBuilder
    private func populated(
        now: Date, calendar: Calendar, activeHabits: [Habit]
    ) -> some View {
        let percent = ProgressMath.windowConsistency(
            habits: activeHabits, answers: answers,
            today: now, days: window.days, calendar: calendar
        )
        let change = ProgressMath.windowChange(
            habits: activeHabits, answers: answers,
            today: now, days: window.days, calendar: calendar
        )
        let series = ProgressMath.dailySeries(
            habits: activeHabits, answers: answers,
            today: now, days: window.days, calendar: calendar
        )

        VStack(alignment: .leading, spacing: 0) {
            summaryBlock(percent: percent, change: change)
                .padding(.top, 28)

            ConsistencyChart(series: series)
                .padding(.top, 20)

            byHabit(now: now, calendar: calendar, activeHabits: activeHabits)
                .padding(.top, 28)
        }
    }

    private func summaryBlock(percent: Int?, change: Int?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(percent.map { "\($0)%" } ?? "—")
                    .font(.bigNumber)
                    .foregroundStyle(Color.textPrimary)
                    .monospacedDigit()
                if let c = change {
                    Text(changeLabel(c))
                        .font(AppFont.body(14, weight: .semibold))
                        .foregroundStyle(changeColor(c))
                        .monospacedDigit()
                        .accessibilityLabel(changeA11y(c))
                }
            }
            Text(window.subheadPhrase)
                .font(AppFont.body(14))
                .foregroundStyle(Color.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - by habit

    @ViewBuilder
    private func byHabit(
        now: Date, calendar: Calendar, activeHabits: [Habit]
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("By habit")
                    .font(AppFont.body(13, weight: .semibold))
                    .foregroundStyle(Color.textSecondary)
                Spacer()
                Text("last 14 days")
                    .font(AppFont.body(12))
                    .foregroundStyle(Color.textTertiary)
            }

            VStack(alignment: .leading, spacing: 18) {
                ForEach(activeHabits) { habit in
                    let data = ProgressMath.perHabit(
                        habit: habit, answers: answers,
                        today: now, calendar: calendar
                    )
                    ProgressHabitRow(habit: habit, data: data)
                }
            }
        }
    }

    // MARK: - change formatting

    private func changeLabel(_ c: Int) -> String {
        if c > 0 { return "↑ \(c)" }
        if c < 0 { return "↓ \(abs(c))" }
        return "→ 0"
    }

    private func changeColor(_ c: Int) -> Color {
        if c > 0 { return Color.did }
        if c < 0 { return Color.warning }
        return Color.textSecondary
    }

    private func changeA11y(_ c: Int) -> String {
        if c > 0 { return "Up \(c) points" }
        if c < 0 { return "Down \(abs(c)) points" }
        return "No change"
    }
}

#if DEBUG
#Preview("Dark · populated") {
    ProgressTabView()
        .modelContainer(PreviewData.populatedContainer())
        .preferredColorScheme(.dark)
}

#Preview("Light · populated") {
    ProgressTabView()
        .modelContainer(PreviewData.populatedContainer())
        .preferredColorScheme(.light)
}

#Preview("Dark · day 1 (no answers)") {
    ProgressTabView()
        .modelContainer(PreviewData.container(prefill: false))
        .preferredColorScheme(.dark)
}

#Preview("Light · day 1 (no answers)") {
    ProgressTabView()
        .modelContainer(PreviewData.container(prefill: false))
        .preferredColorScheme(.light)
}
#endif
