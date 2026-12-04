import SwiftUI

struct TodayHeader: View {
    let date: Date
    let countLine: String
    let dayNumber: Int
    let miniOpacity: Double
    let miniScale: Double
    /// SPEC §4: when answers have been waiting to be exported for more than
    /// 7 days, the count line is replaced with the export reminder in Warning.
    var countLineIsWarning: Bool = false
    /// Debug-only marker. Callers pass `DevTools.isTestModeOn` — always
    /// `false` in Release, so the badge never renders.
    var showsTestBadge: Bool = false

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(formattedDate)
                        .font(.screenTitle)
                        .foregroundStyle(Color.textPrimary)
                    if showsTestBadge {
                        TestBadge()
                    }
                }
                Text(countLine)
                    .font(AppFont.body(14))
                    .foregroundStyle(countLineIsWarning ? Color.warning : Color.textSecondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            MiniDayBadge(dayNumber: dayNumber)
                .opacity(miniOpacity)
                .scaleEffect(miniScale, anchor: .trailing)
                .accessibilityHidden(miniOpacity < 0.5)
                .animation(.easeInOut(duration: 0.15), value: miniOpacity)
        }
        .frame(minHeight: 60)
    }

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEEE, d MMM"
        return formatter.string(from: date)
    }
}

private struct TestBadge: View {
    var body: some View {
        Text("TEST")
            .font(AppFont.body(10, weight: .bold))
            .tracking(1)
            .foregroundStyle(Color.warning)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .overlay(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .stroke(Color.warning, lineWidth: 1)
            )
            .accessibilityLabel("Test mode on")
    }
}
