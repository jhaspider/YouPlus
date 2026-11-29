import SwiftUI

struct CheckInTimeRow: View {
    @Binding var minutesSinceMidnight: Int

    static let lowerBound = 19 * 60        // 7:00 PM
    static let upperBound = 23 * 60 + 30   // 11:30 PM
    static let step = 30

    var body: some View {
        HStack(spacing: 12) {
            Text("Check-in time")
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
        let hour12 = hour24 == 12 ? 12 : hour24 % 12
        return String(format: "%d:%02d PM", hour12, minute)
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

#Preview("Light") {
    StatefulPreview { CheckInTimeRow(minutesSinceMidnight: $0) }
        .padding()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    StatefulPreview { CheckInTimeRow(minutesSinceMidnight: $0) }
        .padding()
        .preferredColorScheme(.dark)
}

private struct StatefulPreview<Content: View>: View {
    @State private var minutes = 21 * 60 + 30
    let content: (Binding<Int>) -> Content

    var body: some View {
        content($minutes)
    }
}
