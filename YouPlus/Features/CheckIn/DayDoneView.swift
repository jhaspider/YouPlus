import SwiftUI

/// SPEC §4 "Day done" · design `09-day-done.dc.html`.
/// A progress ring with Did out of due, a one-word headline and a short
/// line. Done → Progress tab. "Change an answer" opens Change an answer.
struct DayDoneView: View {
    let didCount: Int
    let total: Int
    let onDone: () -> Void
    let onChangeAnswer: () -> Void

    private var message: DayDoneMessage {
        DayDoneMessage.make(did: didCount, total: total)
    }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer(minLength: 120)
                ring
                Text(message.headline)
                    .font(AppFont.display(32))
                    .foregroundStyle(Color.textPrimary)
                    .padding(.top, 36)
                Text(message.subline)
                    .font(.bodyText)
                    .foregroundStyle(Color.textSecondary)
                    .padding(.top, 8)
                    .multilineTextAlignment(.center)
                Spacer()
                Button {
                    onDone()
                } label: {
                    Text("Done")
                        .font(AppFont.body(16, weight: .semibold))
                        .foregroundStyle(Color.onDid)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 54)
                        .background(Color.did, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Done, go to Progress")

                Button("Change an answer") {
                    onChangeAnswer()
                }
                .font(AppFont.body(15))
                .foregroundStyle(Color.textSecondary)
                .frame(minHeight: 44)
                .padding(.top, 4)
            }
            .padding(.horizontal, Spacing.screenSide)
            .padding(.bottom, 20)
        }
    }

    // MARK: - ring

    private var ring: some View {
        ZStack {
            Circle()
                .stroke(Color.track, lineWidth: 10)
                .frame(width: 180, height: 180)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(Color.did, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .frame(width: 180, height: 180)
                .rotationEffect(.degrees(-90))

            Text("\(didCount)/\(max(total, 1))")
                .font(AppFont.display(44))
                .foregroundStyle(Color.textPrimary)
                .accessibilityHidden(true)
        }
        .accessibilityElement()
        .accessibilityLabel("\(didCount) of \(total) done today")
    }

    private var progress: CGFloat {
        guard total > 0 else { return 0 }
        return max(0, min(1, CGFloat(didCount) / CGFloat(total)))
    }
}

#if DEBUG
#Preview("Solid · Dark") {
    DayDoneView(didCount: 3, total: 5, onDone: {}, onChangeAnswer: {})
        .preferredColorScheme(.dark)
}

#Preview("Perfect · Light") {
    DayDoneView(didCount: 5, total: 5, onDone: {}, onChangeAnswer: {})
        .preferredColorScheme(.light)
}

#Preview("Logged · Dark") {
    DayDoneView(didCount: 1, total: 4, onDone: {}, onChangeAnswer: {})
        .preferredColorScheme(.dark)
}
#endif
