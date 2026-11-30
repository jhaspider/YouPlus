import SwiftUI

/// Placeholder for session 8. Shown after the last card in Check-in.
/// The real version has a ring, a one-word headline and an "Edit" link.
struct DayDoneView: View {
    let didCount: Int
    let total: Int
    let onDone: () -> Void

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            VStack(spacing: 24) {
                Text("\(didCount)/\(total)")
                    .font(.bigNumber)
                    .foregroundStyle(Color.textPrimary)
                Text("Day done")
                    .font(.screenTitle)
                    .foregroundStyle(Color.textPrimary)
                Text("The full Day done screen comes next.")
                    .font(.small)
                    .foregroundStyle(Color.textTertiary)
                Button("Done", action: onDone)
                    .font(AppFont.body(16, weight: .semibold))
                    .foregroundStyle(Color.onDid)
                    .frame(minHeight: 54)
                    .frame(maxWidth: .infinity)
                    .background(Color.did, in: Capsule())
                    .padding(.horizontal, Spacing.screenSide)
                    .padding(.top, 8)
            }
            .padding(.horizontal, Spacing.screenSide)
        }
    }
}

#Preview("Dark") {
    DayDoneView(didCount: 3, total: 5, onDone: {})
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    DayDoneView(didCount: 3, total: 5, onDone: {})
        .preferredColorScheme(.light)
}
