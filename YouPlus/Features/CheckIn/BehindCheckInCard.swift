import SwiftUI

/// SPEC §4 "Check-in" · design `08-check-in.dc.html`, "next card behind".
///
/// A minimal preview of the upcoming habit that sits behind the active
/// check-in card. Same rounded shape and colour family, but just the name
/// and question at the bottom — the chrome (close, progress, Undo, icon)
/// appears only when it becomes the top card. The parent interpolates its
/// scale and opacity against drag distance.
struct BehindCheckInCard: View {
    let habit: Habit

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 44, style: .continuous)
                .fill(habit.color.cardBackground)
            VStack(alignment: .leading, spacing: 12) {
                Text(habit.name)
                    .font(AppFont.display(42))
                    .lineLimit(3)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(.white)
                Text(habit.question)
                    .font(AppFont.body(19))
                    .foregroundStyle(Color.white.opacity(0.88))
            }
            .padding(.horizontal, 28)
            // Push name + question to where the top card's name + question
            // sit, so promotion to top is visually continuous: ~32 pt bottom
            // card padding + ~66 pt reserved for the divider + benefit row.
            .padding(.bottom, 98)
        }
        .clipShape(RoundedRectangle(cornerRadius: 44, style: .continuous))
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Dark") {
    BehindCheckInCard(habit: PreviewData.readWeekdays)
        .padding(32)
        .background(Color.appBackground)
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    BehindCheckInCard(habit: PreviewData.monthly)
        .padding(32)
        .background(Color.appBackground)
        .preferredColorScheme(.light)
}
#endif
