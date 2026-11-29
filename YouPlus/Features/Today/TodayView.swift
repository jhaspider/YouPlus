import SwiftUI

/// Placeholder until Today is built in a later session.
struct TodayView: View {
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            VStack(spacing: 8) {
                Text("Today")
                    .font(.screenTitle)
                    .foregroundStyle(Color.textPrimary)
                Text("Coming next.")
                    .font(.bodyText)
                    .foregroundStyle(Color.textSecondary)
            }
        }
    }
}

#Preview { TodayView() }
