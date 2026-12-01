import SwiftUI

/// SPEC §4 "Progress" day-1 state · design `13b-progress-day-1.dc.html`.
/// Faint dotted trend line with a single marker at the start, then the
/// "Your line starts tonight." headline and a one-line hint.
struct ProgressEmptyView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: 120)
            DottedTrendLine()
                .frame(maxWidth: .infinity)
                .frame(height: 130)
                .accessibilityHidden(true)
            Text("Your line starts tonight.")
                .font(AppFont.display(24))
                .foregroundStyle(Color.textPrimary)
                .padding(.top, 36)
            Text("One dot per check-in.")
                .font(AppFont.body(15))
                .foregroundStyle(Color.textSecondary)
                .padding(.top, 10)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Your line starts tonight. One dot per check-in.")
    }
}

/// The dotted "where your line will go" hint from the Day 1 SVG.
private struct DottedTrendLine: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                Path { path in
                    path.move(to: CGPoint(x: 14, y: h * 0.74))
                    path.addCurve(
                        to: CGPoint(x: w, y: h * 0.34),
                        control1: CGPoint(x: w * 0.35, y: h * 0.60),
                        control2: CGPoint(x: w * 0.70, y: h * 0.38)
                    )
                }
                .stroke(
                    Color.track,
                    style: StrokeStyle(
                        lineWidth: 2.5, lineCap: .round,
                        dash: [1, 9]
                    )
                )

                // Marker at the start of the line.
                Circle()
                    .fill(Color.did.opacity(0.14))
                    .frame(width: 28, height: 28)
                    .position(x: 14, y: h * 0.74)
                Circle()
                    .fill(Color.appBackground)
                    .frame(width: 12, height: 12)
                    .overlay(Circle().stroke(Color.did, lineWidth: 2.5))
                    .position(x: 14, y: h * 0.74)
            }
        }
    }
}

#if DEBUG
#Preview("Dark") {
    ProgressEmptyView()
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    ProgressEmptyView()
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.light)
}
#endif
