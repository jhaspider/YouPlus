import SwiftUI

/// SPEC §4 "Progress" · "By habit" row. One habit per row: name + %, a strip
/// of 14 small blocks (Did = habit colour, Missed/unanswered = Track) and the
/// benefit + outcome line coloured by band.
struct ProgressHabitRow: View {
    let habit: Habit
    let data: ProgressMath.PerHabit

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(habit.name)
                    .font(AppFont.body(15))
                    .foregroundStyle(Color.textPrimary)
                Spacer()
                Text(percentLabel)
                    .font(AppFont.body(15))
                    .foregroundStyle(Color.textSecondary)
                    .monospacedDigit()
            }

            daysStrip

            outcomeLine
                .font(AppFont.body(12))
                .lineLimit(2)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(a11yLabel)
    }

    // MARK: - 14-block strip

    private var daysStrip: some View {
        HStack(spacing: 3) {
            // Pad with Track-coloured placeholders when fewer than 14 outcomes
            // exist yet — new habits still show the full strip.
            let padding = max(0, 14 - data.outcomes.count)
            ForEach(0..<padding, id: \.self) { _ in
                block(color: Color.track)
            }
            ForEach(Array(data.outcomes.enumerated()), id: \.offset) { _, outcome in
                block(color: outcome == .did ? habit.color.color : Color.track)
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }

    private func block(color: Color) -> some View {
        RoundedRectangle(cornerRadius: 2, style: .continuous)
            .fill(color)
            .frame(maxWidth: .infinity)
            .frame(height: 8)
    }

    // MARK: - outcome line

    @ViewBuilder
    private var outcomeLine: some View {
        if let band = ProgressMath.outcomeBand(percent: data.percent) {
            if let benefit = habit.benefit, !benefit.isEmpty {
                // "{benefit} · {status}" — benefit in tertiary, status in band colour.
                (
                    Text("\(benefit) · ")
                        .foregroundStyle(Color.textTertiary)
                    + Text(statusText(band))
                        .foregroundStyle(bandColor(band))
                )
            } else {
                // No benefit line → status alone in band colour (SPEC §3).
                Text(statusText(band))
                    .foregroundStyle(bandColor(band))
            }
        } else if let benefit = habit.benefit, !benefit.isEmpty {
            Text(benefit)
                .foregroundStyle(Color.textTertiary)
        }
    }

    // MARK: - formatting

    private var percentLabel: String {
        if let p = data.percent { return "\(p)%" }
        return "—"
    }

    private func statusText(_ band: ProgressMath.OutcomeBand) -> String {
        switch band {
        case .likelyFeelingIt: return "likely feeling it"
        case .startingToShow:  return "starting to show"
        case .needsMore:       return "needs a few more nights"
        }
    }

    private func bandColor(_ band: ProgressMath.OutcomeBand) -> Color {
        switch band {
        case .likelyFeelingIt: return Color.did
        case .startingToShow:  return Color.textSecondary
        case .needsMore:       return Color.warning
        }
    }

    private var a11yLabel: String {
        var parts: [String] = [habit.name]
        if let p = data.percent { parts.append("\(p) percent") }
        if let band = ProgressMath.outcomeBand(percent: data.percent) {
            parts.append(statusText(band))
        }
        return parts.joined(separator: ", ")
    }
}

#if DEBUG
#Preview("Dark · high") {
    ProgressHabitRow(
        habit: PreviewData.walk,
        data: ProgressMath.PerHabit(
            outcomes: [.did, .did, .missed, .did, .did, .did, .missed,
                       .did, .did, .missed, .did, .did, .did, .did],
            percent: 79
        )
    )
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.dark)
}

#Preview("Light · mid") {
    ProgressHabitRow(
        habit: PreviewData.readWeekdays,
        data: ProgressMath.PerHabit(
            outcomes: [.missed, .did, .missed, .did, .missed, .did, .did,
                       .missed, .did, .missed, .did, .did, .did, .missed],
            percent: 57
        )
    )
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.light)
}

#Preview("Dark · low · no benefit") {
    ProgressHabitRow(
        habit: PreviewData.callFridays,
        data: ProgressMath.PerHabit(
            outcomes: Array(repeating: .missed, count: 10) + [.did, .missed, .missed, .missed],
            percent: 7
        )
    )
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.dark)
}
#endif
