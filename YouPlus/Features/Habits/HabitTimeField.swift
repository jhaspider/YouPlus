import SwiftUI

struct HabitTimeField: View {
    @Binding var minutesSinceMidnight: Int?

    var body: some View {
        if let minutes = minutesSinceMidnight {
            HStack(spacing: 16) {
                CircleStepButton(systemName: "minus", disabled: false) {
                    minutesSinceMidnight = adjust(minutes, by: -15)
                }
                .accessibilityLabel("Earlier")

                Text(label(for: minutes))
                    .font(AppFont.display(26))
                    .foregroundStyle(Color.textPrimary)
                    .frame(minWidth: 108)
                    .multilineTextAlignment(.center)
                    .accessibility(addTraits: .updatesFrequently)

                CircleStepButton(systemName: "plus", disabled: false) {
                    minutesSinceMidnight = adjust(minutes, by: 15)
                }
                .accessibilityLabel("Later")

                Spacer()

                Button("Remove") {
                    minutesSinceMidnight = nil
                }
                .font(AppFont.body(14))
                .foregroundStyle(Color.textTertiary)
                .buttonStyle(.plain)
                .frame(minHeight: 44)
            }
        } else {
            Button {
                minutesSinceMidnight = 19 * 60
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .semibold))
                    Text("Add a time")
                        .font(AppFont.body(14, weight: .medium))
                }
                .foregroundStyle(Color.textSecondary)
                .padding(.horizontal, 16)
                .frame(minHeight: 40)
                .overlay(
                    Capsule().strokeBorder(Color.border, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func adjust(_ value: Int, by delta: Int) -> Int {
        let next = (value + delta + 1440) % 1440
        return next
    }

    private func label(for minutes: Int) -> String {
        let hour24 = minutes / 60
        let minute = minutes % 60
        let hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24)
        let suffix = hour24 < 12 ? "AM" : "PM"
        return String(format: "%d:%02d %@", hour12, minute, suffix)
    }
}
