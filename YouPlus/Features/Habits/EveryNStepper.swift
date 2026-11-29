import SwiftUI

struct EveryNStepper: View {
    @Binding var value: Int
    let range: ClosedRange<Int>

    var body: some View {
        HStack(spacing: 16) {
            CircleStepButton(systemName: "minus", disabled: value <= range.lowerBound) {
                value = max(range.lowerBound, value - 1)
            }
            .accessibilityLabel("Fewer days")

            Group {
                Text("Every ")
                    .font(AppFont.body(17))
                    .foregroundStyle(Color.textPrimary)
                + Text("\(value)")
                    .font(AppFont.display(17))
                    .foregroundStyle(Color.textPrimary)
                + Text(" days")
                    .font(AppFont.body(17))
                    .foregroundStyle(Color.textPrimary)
            }
            .accessibilityElement()
            .accessibilityLabel("Every \(value) days")

            CircleStepButton(systemName: "plus", disabled: value >= range.upperBound) {
                value = min(range.upperBound, value + 1)
            }
            .accessibilityLabel("More days")
        }
    }
}

struct CircleStepButton: View {
    let systemName: String
    let disabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.textPrimary)
                .frame(width: 44, height: 44)
                .overlay(Circle().stroke(Color.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .contentShape(Circle())
        .disabled(disabled)
        .opacity(disabled ? 0.35 : 1)
    }
}
