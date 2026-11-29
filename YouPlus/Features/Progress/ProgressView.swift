import SwiftUI

/// Placeholder until Progress is built in a later session.
struct ProgressTabView: View {
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            VStack(spacing: 8) {
                Text("Progress")
                    .font(.screenTitle)
                    .foregroundStyle(Color.textPrimary)
                Text("Coming next.")
                    .font(.bodyText)
                    .foregroundStyle(Color.textSecondary)
            }
        }
    }
}

#Preview { ProgressTabView() }
