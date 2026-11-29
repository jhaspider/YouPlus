import SwiftUI

/// The mountain-and-trail scene in Today's hero. Drawn from the SVG
/// coordinates in `05b-today.dc.html`, scaled to the container.
struct TrailScene: View {
    let weekPosition: Int   // 0…7 — how many days answered this week
    let dayNumber: Int      // "Day N" label

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Seven trail waypoints in the 334×230 design coordinate space.
    private static let waypoints: [CGPoint] = [
        CGPoint(x: 30,  y: 214),
        CGPoint(x: 70,  y: 198),
        CGPoint(x: 108, y: 182),
        CGPoint(x: 136, y: 160),
        CGPoint(x: 156, y: 132),
        CGPoint(x: 172, y: 100),
        CGPoint(x: 186, y: 62)
    ]
    private static let flagTop  = CGPoint(x: 186, y: 16)
    private static let flagTip  = CGPoint(x: 210, y: 24)
    private static let flagBase = CGPoint(x: 186, y: 32)

    var body: some View {
        let palette = TrailPalette.for(scheme: colorScheme)
        TimelineView(.animation(minimumInterval: reduceMotion ? nil : 1.0/30.0, paused: reduceMotion)) { ctx in
            Canvas { context, size in
                let sx = size.width / 334
                let sy = size.height / 230
                let s = CGAffineTransform(scaleX: sx, y: sy)

                // Sky background
                let bgRect = CGRect(origin: .zero, size: size)
                context.fill(Path(bgRect), with: .color(palette.sky))

                // Sun glow — 4.5 s pulse, 0.12 → 0.24 opacity
                let t = ctx.date.timeIntervalSinceReferenceDate
                let pulse = reduceMotion
                    ? 0.14
                    : 0.12 + 0.12 * (0.5 + 0.5 * sin(t * 2 * .pi / 4.5))
                context.fill(
                    ellipse(centre: CGPoint(x: 236, y: 86), radius: 62).applying(s),
                    with: .color(Color.sun.opacity(pulse))
                )
                // Sun core
                context.fill(
                    ellipse(centre: CGPoint(x: 236, y: 86), radius: 34).applying(s),
                    with: .color(Color.sun)
                )

                // Back peak
                context.fill(
                    polygon([
                        (0, 150), (70, 104), (118, 130), (186, 46),
                        (246, 120), (290, 92), (334, 112),
                        (334, 230), (0, 230)
                    ]).applying(s),
                    with: .color(palette.backPeak)
                )

                // Snow cap around the flag pole
                context.fill(
                    polygon([(186, 46), (210, 76), (198, 74), (186, 88), (176, 72), (166, 74)])
                        .applying(s),
                    with: .color(palette.snow.opacity(0.85))
                )

                // Front peak
                context.fill(
                    polygon([
                        (0, 196), (80, 150), (150, 178), (222, 136),
                        (282, 166), (334, 148),
                        (334, 230), (0, 230)
                    ]).applying(s),
                    with: .color(palette.frontPeak)
                )

                // Trail dashed (future) + solid (completed)
                drawTrail(context: context, scaleX: sx, scaleY: sy, palette: palette)

                // Flag pole + flag triangle
                var pole = Path()
                pole.move(to: CGPoint(x: Self.waypoints[6].x * sx, y: Self.waypoints[6].y * sy))
                pole.addLine(to: CGPoint(x: Self.flagTop.x * sx, y: Self.flagTop.y * sy))
                context.stroke(
                    pole,
                    with: .color(palette.snow),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                )
                context.fill(
                    polygon([
                        (Double(Self.flagTop.x),  Double(Self.flagTop.y)),
                        (Double(Self.flagTip.x),  Double(Self.flagTip.y)),
                        (Double(Self.flagBase.x), Double(Self.flagBase.y))
                    ]).applying(s),
                    with: .color(didColor)
                )
            }
            .accessibilityElement()
            .accessibilityLabel(accessibilityLabel)
        }
        .overlay(alignment: .topLeading) {
            dayLabel
                .padding(.top, 18)
                .padding(.leading, 20)
        }
    }

    private var dayLabel: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Day \(dayNumber)")
                .font(AppFont.display(34))
                .foregroundStyle(Color(red: 0xF4/255, green: 0xF4/255, blue: 0xF8/255))
            if dayNumber != 1 {
                Text("of showing up")
                    .font(AppFont.body(13))
                    .foregroundStyle(Color(red: 0xC9/255, green: 0xC9/255, blue: 0xEE/255))
            }
        }
    }

    private var didColor: Color {
        Color.did
    }

    private var accessibilityLabel: String {
        let dayText = "Day \(dayNumber)"
        let progress: String
        switch weekPosition {
        case 0: progress = "the start of this week's trail"
        case 7: progress = "the whole week complete"
        default: progress = "\(weekPosition) of 7 days this week"
        }
        return "\(dayText): \(progress)"
    }

    // MARK: - trail drawing

    private func drawTrail(
        context: GraphicsContext,
        scaleX sx: Double,
        scaleY sy: Double,
        palette: TrailPalette
    ) {
        let waypoints = Self.waypoints
        let did = didColor
        let scaled: (CGPoint) -> CGPoint = { CGPoint(x: $0.x * sx, y: $0.y * sy) }

        // Dashed trail (future + the current waypoint onwards)
        let dashedStart = min(waypoints.count - 1, weekPosition)
        if dashedStart < waypoints.count - 1 {
            var dashed = Path()
            dashed.move(to: scaled(waypoints[dashedStart]))
            for i in (dashedStart + 1)..<waypoints.count {
                dashed.addLine(to: scaled(waypoints[i]))
            }
            context.stroke(
                dashed,
                with: .color(palette.dashedTrail),
                style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [4, 6])
            )
        }

        // Solid trail (completed)
        if weekPosition > 0 {
            var solid = Path()
            solid.move(to: scaled(waypoints[0]))
            for i in 1...min(weekPosition, waypoints.count - 1) {
                solid.addLine(to: scaled(waypoints[i]))
            }
            context.stroke(
                solid,
                with: .color(did),
                style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round)
            )
        }

        // Dots on completed waypoints
        for i in 0..<weekPosition where i < waypoints.count {
            // Don't draw a plain dot on the current waypoint — glow+ring handles it.
            if i == weekPosition && weekPosition < waypoints.count { continue }
            let p = scaled(waypoints[i])
            context.fill(
                Path(ellipseIn: CGRect(x: p.x - 6 * sx, y: p.y - 6 * sy, width: 12 * sx, height: 12 * sy)),
                with: .color(did)
            )
        }

        // Current waypoint: glow halo + filled dot with sky-coloured ring
        let currentIndex = min(weekPosition, waypoints.count - 1)
        let current = scaled(waypoints[currentIndex])
        context.fill(
            Path(ellipseIn: CGRect(x: current.x - 17 * sx, y: current.y - 17 * sy, width: 34 * sx, height: 34 * sy)),
            with: .color(did.opacity(0.22))
        )
        let innerRadius = weekPosition == 0 ? 8.0 : 9.0
        context.fill(
            Path(ellipseIn: CGRect(
                x: current.x - innerRadius * sx,
                y: current.y - innerRadius * sy,
                width: innerRadius * 2 * sx,
                height: innerRadius * 2 * sy
            )),
            with: .color(did)
        )
        if weekPosition > 0 {
            context.stroke(
                Path(ellipseIn: CGRect(
                    x: current.x - innerRadius * sx,
                    y: current.y - innerRadius * sy,
                    width: innerRadius * 2 * sx,
                    height: innerRadius * 2 * sy
                )),
                with: .color(palette.sky),
                lineWidth: 3
            )
        }

        // Empty rings at the remaining waypoints
        for i in (weekPosition + 1)..<(waypoints.count - 1) {
            let p = scaled(waypoints[i])
            let rect = CGRect(x: p.x - 5 * sx, y: p.y - 5 * sy, width: 10 * sx, height: 10 * sy)
            context.fill(Path(ellipseIn: rect), with: .color(palette.emptyRingFill))
            context.stroke(Path(ellipseIn: rect), with: .color(palette.emptyRingStroke), lineWidth: 2)
        }
    }

    // MARK: - path helpers

    private func polygon(_ points: [(Double, Double)]) -> Path {
        var p = Path()
        guard let first = points.first else { return p }
        p.move(to: CGPoint(x: first.0, y: first.1))
        for pt in points.dropFirst() {
            p.addLine(to: CGPoint(x: pt.0, y: pt.1))
        }
        p.closeSubpath()
        return p
    }

    private func ellipse(centre: CGPoint, radius: Double) -> Path {
        Path(ellipseIn: CGRect(
            x: centre.x - radius,
            y: centre.y - radius,
            width: radius * 2,
            height: radius * 2
        ))
    }
}

#Preview("Day 12 · Dark") {
    TrailScene(weekPosition: 3, dayNumber: 12)
        .frame(width: 334, height: 230)
        .background(Color(red: 0x1A/255, green: 0x1B/255, blue: 0x45/255))
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.dark)
}

#Preview("Day 1 · Dark") {
    TrailScene(weekPosition: 0, dayNumber: 1)
        .frame(width: 334, height: 230)
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.dark)
}

#Preview("Day 12 · Light") {
    TrailScene(weekPosition: 3, dayNumber: 12)
        .frame(width: 334, height: 230)
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.light)
}
