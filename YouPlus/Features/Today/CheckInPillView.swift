import SwiftUI

struct CheckInPillView: View {
    let state: CheckInPill.State
    /// Minutes-since-midnight for the configured check-in time — used only to
    /// format "Check-in at 9:30" for the "before" state.
    let checkInTime: Int
    /// Replaces the computed text when set (e.g. "Test mode · check-in open"
    /// from Today). Accessibility label follows the override.
    var labelOverride: String? = nil
    /// Compact form for `.tabViewBottomAccessory` inline placement — no fill
    /// bar, no countdown, just the headline text. SPEC §4 "Check-in pill".
    var isCompact: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathingOn = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: iconName)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(iconColor)
            Text(primaryText)
                .font(AppFont.body(15, weight: .semibold))
                .foregroundStyle(Color.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if !isCompact, case .before(let countdown, _) = state {
                Text("in \(countdown)")
                    .font(.small)
                    .foregroundStyle(Color.textSecondary)
            }
        }
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity, minHeight: 46)
        .background(alignment: .leading) { if !isCompact { fillBar } }
        .background(isCompact ? AnyShapeStyle(.clear) : AnyShapeStyle(Color.surface))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(isCompact ? Color.clear : Color.border, lineWidth: 1))
        .scaleEffect(breathingOn && !isCompact ? 1.02 : 1.0)
        .shadow(
            color: Color.did.opacity(breathingOn && !isCompact ? 0.18 : 0),
            radius: breathingOn && !isCompact ? 28 : 0
        )
        .animation(
            breathingEnabled && !reduceMotion
                ? .easeInOut(duration: 2.25).repeatForever(autoreverses: true)
                : nil,
            value: breathingOn
        )
        .onAppear { breathingOn = breathingEnabled && !reduceMotion }
        .onChange(of: breathingEnabled) { _, newValue in
            breathingOn = newValue && !reduceMotion
        }
        .accessibilityElement()
        .accessibilityLabel(accessibilityLabel)
    }

    @ViewBuilder
    private var fillBar: some View {
        if case .before(_, let percent) = state {
            GeometryReader { geo in
                Rectangle()
                    .fill(Color.did.opacity(0.16))
                    .frame(width: geo.size.width * CGFloat(percent) / 100)
            }
            .allowsHitTesting(false)
        }
    }

    private var breathingEnabled: Bool {
        switch state {
        case .before, .open:  return true
        case .nothingDue, .done: return false
        }
    }

    private var iconName: String {
        switch state {
        case .done: return "checkmark.circle.fill"
        default:    return "moon"
        }
    }

    private var iconColor: Color {
        switch state {
        case .done: return Color.did
        default:    return Color.did
        }
    }

    private var primaryText: String {
        if let labelOverride { return labelOverride }
        switch state {
        case .nothingDue:
            return "Nothing due tonight"
        case .before:
            return "Check-in at \(formatCheckInTime(checkInTime))"
        case .open:
            return "Check-in is open"
        case .done:
            return "Done for today \u{2713}"
        }
    }

    private var accessibilityLabel: String {
        if let labelOverride { return labelOverride }
        switch state {
        case .nothingDue:
            return "Nothing due tonight"
        case .before(let countdown, _):
            return "Check-in at \(formatCheckInTime(checkInTime)), in \(countdown)"
        case .open:
            return "Check-in is open"
        case .done:
            return "Done for today"
        }
    }

    private func formatCheckInTime(_ minutes: Int) -> String {
        let hour24 = minutes / 60
        let minute = minutes % 60
        let hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24)
        if minute == 0 {
            return "\(hour12)"
        }
        return String(format: "%d:%02d", hour12, minute)
    }
}

#Preview("Before · Dark") {
    CheckInPillView(
        state: .before(countdown: "9h 01m", fillPercent: 42),
        checkInTime: 21 * 60 + 30
    )
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.dark)
}

#Preview("Open · Dark") {
    CheckInPillView(state: .open, checkInTime: 21 * 60 + 30)
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.dark)
}

#Preview("Done · Dark") {
    CheckInPillView(state: .done, checkInTime: 21 * 60 + 30)
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.dark)
}

#Preview("Nothing due · Light") {
    CheckInPillView(state: .nothingDue, checkInTime: 21 * 60 + 30)
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.light)
}
