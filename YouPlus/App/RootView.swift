import SwiftUI

/// Temporary root while features are scaffolded.
/// The real root will host the tab bar (Today / Progress / Habits).
struct RootView: View {
    var body: some View {
        ZStack {
            Color.appBackground
                .ignoresSafeArea()
            VStack(spacing: 12) {
                Text("You+")
                    .font(.screenTitle)
                    .foregroundStyle(Color.textPrimary)
                Text("Scaffolding ready. Build Habits next.")
                    .font(.bodyText)
                    .foregroundStyle(Color.textSecondary)
            }
        }
    }
}

#Preview("Light") {
    RootView()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    RootView()
        .preferredColorScheme(.dark)
}
