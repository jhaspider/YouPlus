import SwiftUI

/// SPEC §4 "Day done" · roast card. Level tag in the Missed colour, the roast
/// line in Space Grotesk 20, **Roast me harder** (bumps a level) and
/// **Share** (share sheet with the roast text + GIF). Shows the GIPHY GIF on
/// top when `gifData` is present; Reduce Motion renders just the first frame
/// (SPEC §8).
struct RoastCard: View {
    let level: RoastLevel
    let roastLine: String
    /// Animated-GIF bytes. Nil when GIFs are off, there's no GIPHY key, no
    /// result, or the download failed — the card renders fine without one.
    let gifData: Data?
    /// Required GIPHY attribution ("Powered by GIPHY"). Shown under the GIF.
    let gifAttribution: String?
    let isKindSwitch: Bool
    let onRoastHarder: () -> Void
    let onShare: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let gifData {
                AnimatedGIFView(data: gifData, playsAnimation: !reduceMotion)
                    .frame(height: 196)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .accessibilityLabel("Roast GIF")
                if let gifAttribution {
                    Text(gifAttribution)
                        .font(.tag)
                        .foregroundStyle(Color.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            tag
            Text(roastLine)
                .font(AppFont.display(20))
                .foregroundStyle(Color.textPrimary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            if !isKindSwitch {
                buttonRow
                    .padding(.top, 2)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var tag: some View {
        Text(tagText.uppercased())
            .font(AppFont.body(11, weight: .bold))
            .tracking(0.52)
            .foregroundStyle(Color.missed)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Color.missed.opacity(0.16), in: Capsule())
            .accessibilityHidden(true)
    }

    private var tagText: String {
        isKindSwitch ? "Kind mode" : level.cardTag
    }

    private var buttonRow: some View {
        HStack(spacing: 8) {
            Button(action: onRoastHarder) {
                HStack(spacing: 6) {
                    Image(systemName: "flame")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Roast me harder")
                        .font(AppFont.body(14, weight: .semibold))
                }
                .foregroundStyle(Color.textPrimary)
                .padding(.horizontal, 14)
                .frame(minHeight: 40)
                .overlay(Capsule().stroke(Color.border, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Roast me harder")

            Button(action: onShare) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.textPrimary)
                    .frame(width: 40, height: 40)
                    .overlay(Circle().stroke(Color.border, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Share this roast")
        }
    }
}

#if DEBUG
#Preview("Spicy · Dark") {
    RoastCard(
        level: .spicy,
        roastLine: "Drink water: 2 of 14. Your kidneys just left you on read.",
        gifData: nil,
        gifAttribution: nil,
        isKindSwitch: false,
        onRoastHarder: {},
        onShare: {}
    )
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.dark)
}

#Preview("Savage · Light") {
    RoastCard(
        level: .savage,
        roastLine: "Drink water: 2 of 14. Bestie, you are 60% iced coffee and 40% excuses.",
        gifData: nil,
        gifAttribution: nil,
        isKindSwitch: false,
        onRoastHarder: {},
        onShare: {}
    )
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.light)
}

#Preview("Kind switch · Dark") {
    RoastCard(
        level: .spicy,
        roastLine: "Welcome back. One card at a time.",
        gifData: nil,
        gifAttribution: nil,
        isKindSwitch: true,
        onRoastHarder: {},
        onShare: {}
    )
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.dark)
}
#endif
