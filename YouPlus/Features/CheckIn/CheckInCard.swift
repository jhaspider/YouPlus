import SwiftUI

/// A single check-in card: icon in a tinted circle, name and question on the
/// habit's darkened colour. The parent sizes it with `.frame`; the peeking
/// cards behind the top one get smaller `scale` and heavier `dim`.
struct CheckInCard: View {
    let habit: Habit
    /// 0 = top card (no overlay), ~0.25 = next card, ~0.45 = third card.
    /// Mirrors the brightness 0.75 / 0.55 in the design.
    var dim: Double = 0

    var body: some View {
        VStack(spacing: 24) {
            iconCircle
            Text(habit.name)
                .font(.cardTitle)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.7)
                .foregroundStyle(.white)
            Text(habit.question)
                .font(AppFont.body(18))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.white.opacity(0.86))
        }
        .padding(36)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(habit.color.cardBackground, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .fill(Color.black.opacity(dim))
                .allowsHitTesting(false)
        )
        .shadow(color: Color.black.opacity(0.35), radius: 30, x: 0, y: 24)
    }

    private var iconCircle: some View {
        Image(systemName: habit.icon)
            .font(.system(size: 52, weight: .regular))
            .foregroundStyle(.white)
            .frame(width: 120, height: 120)
            .background(Color.white.opacity(0.12), in: Circle())
    }
}

#if DEBUG
#Preview("Top card · Dark") {
    CheckInCard(habit: PreviewData.walk, dim: 0)
        .frame(width: 350, height: 540)
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.dark)
}

#Preview("Dimmed next card · Light") {
    CheckInCard(habit: PreviewData.readWeekdays, dim: 0.25)
        .frame(width: 350, height: 540)
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.light)
}
#endif
