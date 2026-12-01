import SwiftUI

/// SPEC §4 "Progress" range toggle (7D / 30D / 90D). Three pill-shaped radio
/// buttons; the active one is filled with Surface, others are transparent.
struct RangePicker: View {
    @Binding var selection: ProgressWindow

    var body: some View {
        HStack(spacing: 4) {
            ForEach(ProgressWindow.allCases) { window in
                Button {
                    selection = window
                } label: {
                    Text(window.shortLabel)
                        .font(AppFont.body(13, weight: .semibold))
                        .foregroundStyle(
                            window == selection ? Color.textPrimary : Color.textTertiary
                        )
                        .frame(minWidth: 44, minHeight: 36)
                        .background(
                            Capsule().fill(
                                window == selection ? Color.surface : Color.clear
                            )
                        )
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(window.shortLabel) range")
                .accessibilityAddTraits(window == selection ? .isSelected : [])
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Range")
    }
}

#if DEBUG
#Preview("Dark") {
    RangePicker(selection: .constant(.thirtyDays))
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    RangePicker(selection: .constant(.sevenDays))
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.light)
}
#endif
