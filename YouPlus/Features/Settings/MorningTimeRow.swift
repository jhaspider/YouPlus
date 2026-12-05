import SwiftUI

/// SPEC §4 "Reminders": morning-time stepper. Mirrors `CheckInTimeRow`, but
/// clamped to 5:00 AM – 11:00 AM in 30-minute steps.
struct MorningTimeRow: View {
    @Binding var minutesSinceMidnight: Int

    static let lowerBound = 5 * 60         // 5:00 AM
    static let upperBound = 11 * 60        // 11:00 AM
    static let step = 30

    var body: some View {
        HStack(spacing: 12) {
            Text("Morning time")
                .font(.bodyText)
                .foregroundStyle(Color.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)

            StepButton(systemName: "minus", disabled: minutesSinceMidnight <= Self.lowerBound) {
                adjust(by: -Self.step)
            }
            .accessibilityLabel("Earlier")

            Text(label)
                .font(AppFont.display(18))
                .foregroundStyle(Color.textPrimary)
                .frame(minWidth: 76)
                .multilineTextAlignment(.center)
                .accessibility(addTraits: .updatesFrequently)

            StepButton(systemName: "plus", disabled: minutesSinceMidnight >= Self.upperBound) {
                adjust(by: Self.step)
            }
            .accessibilityLabel("Later")
        }
        .frame(minHeight: 60)
    }

    private var label: String {
        let hour24 = minutesSinceMidnight / 60
        let minute = minutesSinceMidnight % 60
        let hour12 = hour24 == 0 ? 12 : hour24 % 12 == 0 ? 12 : hour24 % 12
        return String(format: "%d:%02d AM", hour12, minute)
    }

    private func adjust(by delta: Int) {
        let next = minutesSinceMidnight + delta
        minutesSinceMidnight = max(Self.lowerBound, min(Self.upperBound, next))
    }
}

private struct StepButton: View {
    let systemName: String
    let disabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.textPrimary)
                .frame(width: 40, height: 40)
                .overlay {
                    Circle().stroke(Color.border, lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .contentShape(Circle())
        .disabled(disabled)
        .opacity(disabled ? 0.35 : 1)
    }
}

#if DEBUG
#Preview("Light") {
    StatefulPreview { MorningTimeRow(minutesSinceMidnight: $0) }
        .padding()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    StatefulPreview { MorningTimeRow(minutesSinceMidnight: $0) }
        .padding()
        .preferredColorScheme(.dark)
}

private struct StatefulPreview<Content: View>: View {
    @State private var minutes = 8 * 60
    let content: (Binding<Int>) -> Content

    var body: some View {
        content($minutes)
    }
}
#endif
