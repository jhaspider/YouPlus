import SwiftUI

/// SPEC §4 "Progress": the period button in the top-right. One pill that
/// cycles This week → This month → This year on each tap, with three dots
/// showing where you are in the cycle.
struct PeriodButton: View {
    @Binding var selection: ProgressPeriod
    var onCycle: () -> Void = {}

    var body: some View {
        Button {
            selection = selection.next
            onCycle()
        } label: {
            HStack(spacing: 10) {
                Text(selection.label)
                    .font(AppFont.body(14, weight: .semibold))
                    .foregroundStyle(Color.textPrimary)
                dots
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 40)
            .background(Capsule().fill(Color.track))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(a11yLabel)
        .accessibilityHint("Double tap to switch period.")
    }

    private var dots: some View {
        HStack(spacing: 3) {
            ForEach(ProgressPeriod.allCases) { period in
                Circle()
                    .fill(period == selection ? Color.textPrimary : Color.textTertiary.opacity(0.5))
                    .frame(width: 5, height: 5)
            }
        }
        .accessibilityHidden(true)
    }

    private var a11yLabel: String {
        "Period: \(selection.label). Tap for \(selection.next.label)."
    }
}

#if DEBUG
#Preview("Dark") {
    PeriodButton(selection: .constant(.week))
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    PeriodButton(selection: .constant(.month))
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.light)
}
#endif
