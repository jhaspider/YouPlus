import SwiftUI

/// The round 56 pt "Day N" badge shown beside the date once the trail has
/// collapsed. Same colour palette as `TrailScene`.
struct MiniDayBadge: View {
    let dayNumber: Int

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let palette = TrailPalette.for(scheme: colorScheme)
        ZStack(alignment: .bottom) {
            Canvas { context, size in
                let sx = size.width / 56
                let sy = size.height / 56
                let s = CGAffineTransform(scaleX: sx, y: sy)
                let clip = Path(ellipseIn: CGRect(x: 2 * sx, y: 2 * sy, width: 52 * sx, height: 52 * sy))
                context.clip(to: clip)
                // Sky
                context.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .color(palette.sky)
                )
                // Sun
                context.fill(
                    Path(ellipseIn: CGRect(x: (40 - 7) * sx, y: (18 - 7) * sy, width: 14 * sx, height: 14 * sy)),
                    with: .color(Color.sun)
                )
                // Back peak
                context.fill(
                    polygon([(0, 40), (14, 30), (22, 35), (32, 18), (44, 32), (56, 28), (56, 56), (0, 56)])
                        .applying(s),
                    with: .color(palette.backPeak)
                )
                // Front peak
                context.fill(
                    polygon([(0, 50), (18, 42), (30, 47), (44, 40), (56, 45), (56, 56), (0, 56)])
                        .applying(s),
                    with: .color(palette.frontPeak)
                )
            }
            .frame(width: 56, height: 56)
            .overlay(
                Circle()
                    .inset(by: 1)
                    .stroke(Color.did, lineWidth: 2)
            )

            Text("Day \(dayNumber)")
                .font(AppFont.body(10, weight: .bold))
                .foregroundStyle(Color.onDid)
                .padding(.horizontal, 7)
                .padding(.vertical, 1)
                .background(Capsule().fill(Color.did))
                .offset(y: 2)
        }
        .frame(width: 56, height: 56)
        .accessibilityElement()
        .accessibilityLabel("Day \(dayNumber)")
    }

    private func polygon(_ points: [(Double, Double)]) -> Path {
        var p = Path()
        guard let first = points.first else { return p }
        p.move(to: CGPoint(x: first.0, y: first.1))
        for pt in points.dropFirst() { p.addLine(to: CGPoint(x: pt.0, y: pt.1)) }
        p.closeSubpath()
        return p
    }
}

#Preview("Dark") {
    MiniDayBadge(dayNumber: 12)
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    MiniDayBadge(dayNumber: 1)
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.light)
}
