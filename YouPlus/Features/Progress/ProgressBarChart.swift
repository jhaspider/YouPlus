import SwiftUI

/// SPEC §4 "Progress" bars · design `13-progress.dc.html`.
///
/// One tappable bar per unit in the current period (day for Week/Month,
/// month for Year). The selected bar is a solid Did; the rest are faded.
/// VoiceOver reads each bar's date and value.
struct ProgressBarChart: View {
    let bars: [ProgressMath.Bar]
    /// Which period is active — used to format per-bar accessibility labels.
    let period: ProgressPeriod
    @Binding var selectedIndex: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            barsRow
            ticksRow
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(groupLabel)
    }

    // MARK: - bars

    private var barsRow: some View {
        GeometryReader { geo in
            HStack(alignment: .bottom, spacing: gap) {
                ForEach(bars.indices, id: \.self) { index in
                    bar(at: index, totalHeight: geo.size.height)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: 132)
    }

    @ViewBuilder
    private func bar(at index: Int, totalHeight: CGFloat) -> some View {
        let item = bars[index]
        let isSelected = index == selectedIndex
        let fraction = Double(item.percent ?? 0) / 100.0
        let height = max(4, CGFloat(fraction) * totalHeight)

        Button {
            selectedIndex = index
        } label: {
            ZStack(alignment: .bottom) {
                Color.clear
                RoundedRectangle(cornerRadius: barRadius, style: .continuous)
                    .fill(Color.did)
                    .opacity(isSelected ? 1 : 0.38)
                    .frame(height: height)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(barA11yLabel(for: item))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - axis ticks

    private var ticksRow: some View {
        HStack {
            Text(leftTick)
            Spacer()
            Text(middleTick)
            Spacer()
            Text(rightTick)
        }
        .font(AppFont.body(11))
        .foregroundStyle(Color.textTertiary)
        .accessibilityHidden(true)
    }

    private var leftTick: String {
        bars.first.map { formatter.tick(for: $0.date, position: .left, period: period) } ?? ""
    }

    private var middleTick: String {
        guard !bars.isEmpty else { return "" }
        let mid = bars[bars.count / 2]
        return formatter.tick(for: mid.date, position: .middle, period: period)
    }

    private var rightTick: String {
        bars.last.map { formatter.tick(for: $0.date, position: .right, period: period) } ?? ""
    }

    // MARK: - layout tuning

    private var gap: CGFloat {
        bars.count > 20 ? 3 : 8
    }

    private var barRadius: CGFloat {
        bars.count > 20 ? 3 : 8
    }

    // MARK: - accessibility

    private var groupLabel: String {
        "Consistency chart. Tap a bar for its date and value."
    }

    private func barA11yLabel(for bar: ProgressMath.Bar) -> String {
        let date = formatter.fullDate(for: bar.date, period: period)
        guard let p = bar.percent else {
            return "\(date), no data."
        }
        switch period {
        case .week, .month:
            return "\(date), \(p) percent, \(bar.didCount) of \(bar.dueCount) done."
        case .year:
            return "\(date), \(p) percent of habits done."
        }
    }

    private var formatter: ProgressChartFormatter { ProgressChartFormatter() }
}

/// Small helper that turns bar dates into per-period labels. Lives next to the
/// chart because its only job is to format the selected-bar line and the
/// three axis ticks.
struct ProgressChartFormatter {
    enum TickPosition { case left, middle, right }

    /// Selected-bar header line (SPEC §4 "Progress"):
    /// Week/Month: "Wed 25 Nov · 80% · 4 of 5 done" / "Fri 27 Nov · today"
    /// Year:       "October · 61% of habits done"
    func selectedLabel(
        for bar: ProgressMath.Bar,
        isLast: Bool,
        period: ProgressPeriod,
        today: Date,
        calendar: Calendar = .current
    ) -> (title: String, detail: String) {
        switch period {
        case .week, .month:
            let title = shortDay(bar.date)
            if isLast {
                return (title, "today")
            }
            if let p = bar.percent {
                return (title, "\(p)% · \(bar.didCount) of \(bar.dueCount) done")
            }
            return (title, "nothing due")
        case .year:
            let title = monthName(bar.date)
            if let p = bar.percent {
                return (title, "\(p)% of habits done")
            }
            return (title, "nothing due")
        }
    }

    func fullDate(for date: Date, period: ProgressPeriod) -> String {
        switch period {
        case .week, .month: return fullDay(date)
        case .year:         return monthName(date)
        }
    }

    func tick(for date: Date, position: TickPosition, period: ProgressPeriod) -> String {
        switch period {
        case .week:
            if position == .right { return "Today" }
            return weekdayShort(date)
        case .month:
            if position == .right { return "Today" }
            return shortMonthDay(date)
        case .year:
            return monthShort(date)
        }
    }

    // MARK: - formatters

    private func shortDay(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "EEE d MMM"
        return f.string(from: date)
    }

    private func fullDay(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "EEEE d MMMM"
        return f.string(from: date)
    }

    private func monthName(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "LLLL"
        return f.string(from: date)
    }

    private func monthShort(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "LLL"
        return f.string(from: date)
    }

    private func weekdayShort(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "EEE"
        return f.string(from: date)
    }

    private func shortMonthDay(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "d MMM"
        return f.string(from: date)
    }
}

#if DEBUG
#Preview("Week · Dark") {
    PreviewHost(period: .week)
        .preferredColorScheme(.dark)
}

#Preview("Month · Light") {
    PreviewHost(period: .month)
        .preferredColorScheme(.light)
}

#Preview("Year · Dark") {
    PreviewHost(period: .year)
        .preferredColorScheme(.dark)
}

private struct PreviewHost: View {
    let period: ProgressPeriod
    @State private var selectedIndex: Int = 0

    var body: some View {
        let bars = makeBars(for: period)
        VStack(alignment: .leading, spacing: 12) {
            ProgressBarChart(
                bars: bars, period: period, selectedIndex: $selectedIndex
            )
        }
        .padding()
        .background(Color.appBackground)
        .onAppear { selectedIndex = bars.count - 1 }
    }

    private func makeBars(for period: ProgressPeriod) -> [ProgressMath.Bar] {
        let cal = Calendar.current
        let today = Date.now
        switch period {
        case .week:
            return (0..<7).reversed().map { offset in
                let day = cal.date(byAdding: .day, value: -offset, to: today) ?? today
                let pct = (20...90).randomElement() ?? 50
                return ProgressMath.Bar(date: day, percent: pct, didCount: pct / 20, dueCount: 5)
            }
        case .month:
            return (0..<27).map { offset in
                let day = cal.date(byAdding: .day, value: -26 + offset, to: today) ?? today
                let pct = (20...95).randomElement() ?? 50
                return ProgressMath.Bar(date: day, percent: pct, didCount: pct / 20, dueCount: 5)
            }
        case .year:
            return (0..<11).map { k in
                let date = cal.date(from: DateComponents(year: 2026, month: k + 1, day: 1)) ?? today
                let pct = 40 + k * 2
                return ProgressMath.Bar(date: date, percent: pct, didCount: pct, dueCount: 100)
            }
        }
    }
}
#endif
