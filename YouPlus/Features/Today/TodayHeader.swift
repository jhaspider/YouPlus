import SwiftUI

struct TodayHeader: View {
    let date: Date
    let countLine: String
    let dayNumber: Int
    let miniOpacity: Double
    let miniScale: Double

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(formattedDate)
                    .font(.screenTitle)
                    .foregroundStyle(Color.textPrimary)
                Text(countLine)
                    .font(AppFont.body(14))
                    .foregroundStyle(Color.textSecondary)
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
