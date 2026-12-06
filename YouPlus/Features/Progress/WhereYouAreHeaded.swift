import SwiftUI

/// Day done variant — one outlined row with the trend icon and the plain
/// projection (SPEC §4 "Day done" · "Where you're headed:").
struct WhereYouAreHeadedRow: View {
    let projectionLine: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.did)
                .padding(.top, 1)
            (
                Text("Where you're headed: ")
                    .foregroundStyle(Color.textPrimary)
                    .font(AppFont.body(14, weight: .semibold))
                + Text(projectionLine)
                    .foregroundStyle(Color.textSecondary)
                    .font(AppFont.body(14))
            )
            .lineSpacing(2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.border, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Where you're headed: \(projectionLine)")
    }
}

/// Progress variant — a filled card with the projection in display font and
/// an optional roast line under it. The roast line is hidden when Roast
/// mode is off (SPEC §4 "Progress").
struct WhereYouAreHeadedCard: View {
    let projectionLine: String
    let roastLine: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.textTertiary)
                Text("WHERE YOU'RE HEADED")
                    .font(AppFont.body(12, weight: .semibold))
                    .tracking(0.72)
                    .foregroundStyle(Color.textTertiary)
            }
            Text(projectionLine)
                .font(AppFont.display(20))
                .foregroundStyle(Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if let roastLine {
                Text(roastLine)
                    .font(AppFont.body(14))
                    .foregroundStyle(Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Row · Dark") {
    WhereYouAreHeadedRow(
        projectionLine: "At this pace, by 31 May: Walk becomes automatic. Drink water needs work."
    )
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.dark)
}

#Preview("Card with roast · Dark") {
    WhereYouAreHeadedCard(
        projectionLine: "At this pace, by 31 May: Walk becomes automatic. Drink water needs work.",
        roastLine: "Drink water is at 14%. Your kidneys just left you on read."
    )
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.dark)
}

#Preview("Card plain · Light") {
    WhereYouAreHeadedCard(
        projectionLine: "At this pace, by 31 May: Walk becomes automatic. Drink water needs work.",
        roastLine: nil
    )
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.light)
}
#endif
