import SwiftUI
import SwiftData

/// SPEC §4 "Progress" · designs `13-progress.dc.html` + `L-progress-light.dc.html`.
///
/// Title + a single period button in the top-right that cycles This week →
/// This month → This year. Big consistency % with its vs-last change, a
/// selected-bar line, a tappable bar chart with axis ticks, then the quieter
/// "By habit" list. On day one (no answers at all), the Day-1 state replaces
/// everything below the title.
struct ProgressTabView: View {
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query(sort: \Answer.day) private var answers: [Answer]
    @Query private var settingsList: [AppSettings]
    @State private var period: ProgressPeriod = .week
    @State private var selectedIndex: Int = 0
    @State private var hasPinnedInitialSelection = false

    private var roastLevel: RoastLevel {
        settingsList.first?.roastLevel ?? .spicy
    }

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
        let hasAnyAnswer = !answers.isEmpty

        ZStack {
            Color.appBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header(showsPeriod: hasAnyAnswer)

                    if hasAnyAnswer {
                        populated(now: now, calendar: calendar)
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

    // MARK: - header (title + period button)

    @ViewBuilder
    private func header(showsPeriod: Bool) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Progress")
                .font(.screenTitle)
                .foregroundStyle(Color.textPrimary)
            Spacer()
            if showsPeriod {
                PeriodButton(selection: $period) {
                    // Reset the bar selection when the user flips period so
                    // the "today / this month" bar stays pinned by default.
                    selectedIndex = Int.max
                }
            }
        }
    }

    // MARK: - populated body

    @ViewBuilder
    private func populated(now: Date, calendar: Calendar) -> some View {
        let percent = ProgressMath.periodConsistency(
            period: period, habits: habits, answers: answers,
            today: now, calendar: calendar
        )
        let change = ProgressMath.periodChange(
            period: period, habits: habits, answers: answers,
            today: now, calendar: calendar
        )
        let bars = ProgressMath.periodBars(
            period: period, habits: habits, answers: answers,
            today: now, calendar: calendar
        )

        VStack(alignment: .leading, spacing: 0) {
            summaryBlock(percent: percent, change: change, now: now, calendar: calendar)
                .padding(.top, 22)

            selectedBarLine(bars: bars, now: now, calendar: calendar)
                .padding(.top, 20)

            ProgressBarChart(
                bars: bars,
                period: period,
                selectedIndex: barBinding(count: bars.count)
            )
            .padding(.top, 10)

            whereYouAreHeaded(now: now, calendar: calendar)
                .padding(.top, 28)

            byHabit(now: now, calendar: calendar)
                .padding(.top, 30)
        }
        .onChange(of: bars.count, initial: true) { _, count in
            // Latest bar selected by default, per SPEC §4 "Progress".
            if !hasPinnedInitialSelection || selectedIndex >= count {
                selectedIndex = max(0, count - 1)
                hasPinnedInitialSelection = true
            }
        }
    }

    private func barBinding(count: Int) -> Binding<Int> {
        Binding(
            get: { min(max(0, selectedIndex), max(0, count - 1)) },
            set: { selectedIndex = $0 }
        )
    }

    private func summaryBlock(
        percent: Int?, change: Int?, now: Date, calendar: Calendar
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(percent.map { "\($0)%" } ?? "—")
                    .font(.bigNumber)
                    .foregroundStyle(Color.textPrimary)
                    .monospacedDigit()
                if let c = change {
                    Text(changeLabel(c, now: now, calendar: calendar))
                        .font(AppFont.body(14, weight: .semibold))
                        .foregroundStyle(changeColor(c))
                        .monospacedDigit()
                        .accessibilityLabel(changeA11y(c, now: now, calendar: calendar))
                }
            }
            Text(period.subheadPhrase(today: now, calendar: calendar))
                .font(AppFont.body(14))
                .foregroundStyle(Color.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func selectedBarLine(
        bars: [ProgressMath.Bar], now: Date, calendar: Calendar
    ) -> some View {
        if bars.isEmpty {
            EmptyView()
        } else {
            let safeIndex = min(max(0, selectedIndex), bars.count - 1)
            let isLast = safeIndex == bars.count - 1
            let formatted = ProgressChartFormatter().selectedLabel(
                for: bars[safeIndex], isLast: isLast, period: period,
                today: now, calendar: calendar
            )
            (
                Text(formatted.title)
                    .font(AppFont.body(14, weight: .semibold))
                    .foregroundStyle(Color.textPrimary)
                + Text(" \(formatted.detail)")
                    .font(AppFont.body(14))
                    .foregroundStyle(Color.textSecondary)
            )
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Selected: \(formatted.title), \(formatted.detail)")
        }
    }

    // MARK: - where you're headed

    private func whereYouAreHeaded(now: Date, calendar: Calendar) -> some View {
        // SPEC §8: "Progress reuses the latest projection and roast; refresh
        // at most once a day." Prefer the cached reply when it's from today;
        // otherwise fall back to the plain projection + RoastLines.
        let cached = cachedReplyForToday(now: now, calendar: calendar)
        let projectionLine: String
        let roastLine: String?
        if let cached {
            projectionLine = cached.projection
            roastLine = roastLevel.isOn ? cached.roast : nil
        } else {
            let summary = Projection.summary(
                habits: habits, answers: answers, today: now, calendar: calendar
            )
            projectionLine = Projection.plainLine(summary: summary, calendar: calendar)
            roastLine = roastLevel.isOn ? roastLineForProgress(now: now, calendar: calendar) : nil
        }
        return WhereYouAreHeadedCard(projectionLine: projectionLine, roastLine: roastLine)
    }

    private func cachedReplyForToday(now: Date, calendar: Calendar) -> RoastReply? {
        guard let settings = settingsList.first,
              let day = settings.latestRoastReplyDay,
              let json = settings.latestRoastReplyJSON
        else { return nil }
        guard calendar.startOfDay(for: day) == calendar.startOfDay(for: now) else {
            return nil
        }
        return RoastReply.decode(from: json)
    }

    /// Progress reuses "today's" roast seed so the card stays stable across a
    /// day (SPEC §8: "refresh at most once a day") without needing persistence.
    private func roastLineForProgress(now: Date, calendar: Calendar) -> String {
        let dueHabits = TodayFilter.habitsDueToday(habits, on: now, calendar: calendar)
        let todayStart = calendar.startOfDay(for: now)
        let todayAnswers = answers.filter {
            calendar.startOfDay(for: $0.day) == todayStart
        }
        let tonightDid = todayAnswers.filter { $0.value == .did }.count
        let tonightDue = max(dueHabits.count, todayAnswers.count)
        let context = RoastContextBuilder.make(
            habits: habits, answers: answers,
            tonightDid: tonightDid, tonightDue: tonightDue,
            today: now, calendar: calendar
        )
        let seed = calendar.ordinality(of: .day, in: .year, for: now) ?? 1
        return RoastLines.pick(level: roastLevel, context: context, seed: seed)
    }

    // MARK: - by habit

    @ViewBuilder
    private func byHabit(now: Date, calendar: Calendar) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("By habit")
                    .font(AppFont.body(13, weight: .semibold))
                    .foregroundStyle(Color.textSecondary)
                Spacer()
                Text("last 14 days")
                    .font(AppFont.body(12))
                    .foregroundStyle(Color.textTertiary)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(habits.enumerated()), id: \.element.id) { index, habit in
                    let data = ProgressMath.perHabit(
                        habit: habit, answers: answers,
                        today: now, calendar: calendar
                    )
                    ProgressHabitRow(habit: habit, data: data)
                        .padding(.vertical, 12)
                    if index < habits.count - 1 {
                        Divider().overlay(Color.border.opacity(0.6))
                    }
                }
            }
        }
    }

    // MARK: - change formatting

    private func changeLabel(_ c: Int, now: Date, calendar: Calendar) -> String {
        let suffix = period.changeSuffix(today: now, calendar: calendar)
        if c > 0 { return "↑ \(c) \(suffix)" }
        if c < 0 { return "↓ \(abs(c)) \(suffix)" }
        return "→ 0 \(suffix)"
    }

    private func changeColor(_ c: Int) -> Color {
        if c > 0 { return Color.did }
        if c < 0 { return Color.warning }
        return Color.textSecondary
    }

    private func changeA11y(_ c: Int, now: Date, calendar: Calendar) -> String {
        let suffix = period.changeSuffix(today: now, calendar: calendar)
        if c > 0 { return "Up \(c) points \(suffix)" }
        if c < 0 { return "Down \(abs(c)) points \(suffix)" }
        return "No change \(suffix)"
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
