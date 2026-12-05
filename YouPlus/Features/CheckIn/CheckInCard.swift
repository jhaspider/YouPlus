import SwiftUI

/// SPEC §4 "Check-in" · design `08-check-in.dc.html`.
///
/// One full-bleed card in the habit's darkened colour. Runs edge to edge
/// with all four corners rounded 44 pt (continuous) to match the device's
/// corner radius — at rest it looks full-screen, once it moves it reads as
/// a card. Content is clipped to the same shape. Top controls (close,
/// "Tonight · X of Y", Undo) sit inside the card. The DID / MISSED stamps
/// fade in as the parent drags the card horizontally.
struct CheckInCard: View {
    let habit: Habit
    /// "About last night · Thu 26 Nov" when this card is a previous-day
    /// answer per SPEC §4 "Check-in". Nil for same-day cards.
    let aboutLastNightLabel: String?
    /// 1-based position in the session for the header text.
    let position: Int
    let total: Int
    /// Fraction of the progress bar fill — cards completed so far / total.
    let progress: Double
    /// Dimmed on the first card, SPEC §4.
    let canUndo: Bool
    /// Signed horizontal drag from the parent, drives stamp opacities.
    let dragX: CGFloat
    let onClose: () -> Void
    let onUndo: () -> Void

    /// Same 110 pt threshold the parent uses to commit the answer, so stamps
    /// hit 100 % opacity exactly when a release would fire.
    private let stampThreshold: CGFloat = 110

    var body: some View {
        ZStack(alignment: .top) {
            cardShape
            content
            stamps
        }
        .foregroundStyle(.white)
        .clipShape(RoundedRectangle(cornerRadius: 44, style: .continuous))
    }

    // MARK: - card background

    private var cardShape: some View {
        RoundedRectangle(cornerRadius: 44, style: .continuous)
            .fill(habit.color.cardBackground)
    }

    // MARK: - card content

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            topControls
                .padding(.top, 62) // clear status bar / Dynamic Island
            iconCircle
                .padding(.top, 36)
            Spacer(minLength: 24)
            textBlock
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var topControls: some View {
        HStack(alignment: .center) {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.85))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close check-in")

            Spacer()

            VStack(spacing: 8) {
                Text("TONIGHT · \(position) OF \(total)")
                    .font(AppFont.body(12, weight: .semibold))
                    .tracking(1)
                    .foregroundStyle(Color.white.opacity(0.8))
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.2))
                        .frame(width: 110, height: 4)
                    Capsule().fill(Color.white)
                        .frame(width: 110 * clampedProgress, height: 4)
                }
                .accessibilityHidden(true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Card \(position) of \(total)")

            Spacer()

            Button(action: onUndo) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(canUndo ? 0.85 : 0.3))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .disabled(!canUndo)
            .accessibilityLabel("Undo last answer")
        }
    }

    private var iconCircle: some View {
        Image(systemName: habit.icon)
            .font(.system(size: 30, weight: .regular))
            .foregroundStyle(.white)
            .frame(width: 64, height: 64)
            .background(Color.white.opacity(0.14), in: Circle())
            .accessibilityHidden(true)
    }

    private var textBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let aboutLastNightLabel {
                aboutLastNightChip(label: aboutLastNightLabel)
            }
            Text(habit.name)
                .font(AppFont.display(42))
                .lineLimit(3)
                .minimumScaleFactor(0.6)
                .foregroundStyle(.white)
            Text(habit.question)
                .font(AppFont.body(19))
                .foregroundStyle(Color.white.opacity(0.88))
            if let benefit = habit.benefit, !benefit.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Rectangle()
                        .fill(Color.white.opacity(0.16))
                        .frame(height: 1)
                    Text(benefit)
                        .font(.small)
                        .foregroundStyle(Color.white.opacity(0.7))
                }
                .padding(.top, 6)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func aboutLastNightChip(label: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "arrow.uturn.backward")
                .font(.system(size: 11, weight: .bold))
            Text(label)
                .font(AppFont.body(13, weight: .semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.16), in: Capsule())
        .accessibilityLabel(label)
    }

    // MARK: - stamps

    private var stamps: some View {
        HStack(alignment: .top) {
            stamp(text: "DID", color: Color.did, angle: -10)
                .opacity(didOpacity)
            Spacer()
            stamp(text: "MISSED", color: Color.missed, angle: 10)
                .opacity(missedOpacity)
        }
        .padding(.horizontal, 28)
        .padding(.top, 120)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func stamp(text: String, color: Color, angle: Double) -> some View {
        Text(text)
            .font(AppFont.display(22))
            .tracking(1)
            .foregroundStyle(color)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(color, lineWidth: 2.5)
            )
            .rotationEffect(.degrees(angle))
    }

    // MARK: - derived

    private var clampedProgress: Double {
        max(0, min(1, progress))
    }

    private var didOpacity: Double {
        max(0, min(1, Double(dragX) / Double(stampThreshold)))
    }

    private var missedOpacity: Double {
        max(0, min(1, Double(-dragX) / Double(stampThreshold)))
    }
}

#if DEBUG
#Preview("Dark") {
    VStack(spacing: 0) {
        CheckInCard(
            habit: PreviewData.walk,
            aboutLastNightLabel: nil,
            position: 2,
            total: 5,
            progress: 0.2,
            canUndo: true,
            dragX: 0,
            onClose: {},
            onUndo: {}
        )
    }
    .background(Color.appBackground)
    .preferredColorScheme(.dark)
}

#Preview("Dark · about last night") {
    CheckInCard(
        habit: PreviewData.walk,
        aboutLastNightLabel: "About last night · Thu 26 Nov",
        position: 1,
        total: 5,
        progress: 0,
        canUndo: false,
        dragX: 0,
        onClose: {},
        onUndo: {}
    )
    .background(Color.appBackground)
    .preferredColorScheme(.dark)
}

#Preview("Light · dragging right") {
    CheckInCard(
        habit: PreviewData.readWeekdays,
        aboutLastNightLabel: nil,
        position: 1,
        total: 5,
        progress: 0,
        canUndo: false,
        dragX: 70,
        onClose: {},
        onUndo: {}
    )
    .background(Color.appBackground)
    .preferredColorScheme(.light)
}
#endif
