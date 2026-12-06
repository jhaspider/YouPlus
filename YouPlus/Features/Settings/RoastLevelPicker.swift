import SwiftUI

/// SPEC §4 "Roast mode" four-way switch: Off / Mild / Spicy / Savage. Same
/// shape as `AppearancePicker` so the two settings rows line up visually.
struct RoastLevelPicker: View {
    @Binding var level: RoastLevel

    var body: some View {
        HStack(spacing: 4) {
            ForEach(RoastLevel.allCases) { option in
                RoastLevelButton(
                    option: option,
                    selected: level == option
                ) {
                    level = option
                }
            }
        }
        .padding(4)
        .background(Color.track, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct RoastLevelButton: View {
    let option: RoastLevel
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(option.label)
                .font(AppFont.body(14, weight: .semibold))
                .foregroundStyle(selected ? Color.appBackground : Color.textSecondary)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(selected ? Color.textPrimary : .clear)
                )
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

extension RoastLevel {
    /// Sample line shown under the picker (SPEC §4 "Roast mode" · design
    /// `06a-settings.dc.html`). Changes with the current pick so the user
    /// can hear what each level sounds like before committing.
    var sampleLine: String {
        switch self {
        case .off:
            return "Plain mode. Just your numbers, no commentary."
        case .mild:
            return "\u{201C}Water: 2 of 7. Your plants are drinking more than you.\u{201D}"
        case .spicy:
            return "\u{201C}Water: 2 of 7. Your kidneys just left you on read.\u{201D}"
        case .savage:
            return "\u{201C}Water: 2 of 7. Bestie, you are 60% iced coffee and 40% excuses.\u{201D}"
        }
    }
}

#if DEBUG
#Preview("Light") {
    StatefulPreview { RoastLevelPicker(level: $0) }
        .padding()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    StatefulPreview { RoastLevelPicker(level: $0) }
        .padding()
        .preferredColorScheme(.dark)
}

private struct StatefulPreview<Content: View>: View {
    @State private var level: RoastLevel = .spicy
    let content: (Binding<RoastLevel>) -> Content

    var body: some View {
        content($level)
    }
}
#endif
