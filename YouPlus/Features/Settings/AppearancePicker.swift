import SwiftUI

struct AppearancePicker: View {
    @Binding var appearance: AppAppearance

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppAppearance.allCases, id: \.self) { option in
                AppearanceButton(
                    option: option,
                    selected: appearance == option
                ) {
                    appearance = option
                }
            }
        }
        .padding(4)
        .background(Color.track, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct AppearanceButton: View {
    let option: AppAppearance
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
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

    private var label: String {
        switch option {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        case .auto:   return "Auto"
        }
    }
}

extension AppAppearance {
    var hintText: String {
        switch self {
        case .system: return "Follows your iPhone's Light or Dark setting."
        case .light:  return "Always light."
        case .dark:   return "Always dark."
        case .auto:   return "Light by day, dark from your check-in time."
        }
    }
}

#Preview("Light") {
    StatefulPreview { AppearancePicker(appearance: $0) }
        .padding()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    StatefulPreview { AppearancePicker(appearance: $0) }
        .padding()
        .preferredColorScheme(.dark)
}

private struct StatefulPreview<Content: View>: View {
    @State private var appearance: AppAppearance = .system
    let content: (Binding<AppAppearance>) -> Content

    var body: some View {
        content($appearance)
    }
}
