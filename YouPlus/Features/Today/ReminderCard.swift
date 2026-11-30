import SwiftUI

struct ReminderCard: View {
    let habit: Habit

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(habit.color.color.opacity(0.18))
                    .frame(width: 40, height: 40)
                Image(systemName: habit.icon)
                    .font(.system(size: 18, weight: .regular))
                    .foregroundStyle(habit.color.color)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(habit.name)
                    .font(AppFont.body(16, weight: .semibold))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                if let benefit = habit.benefit, !benefit.isEmpty {
                    Text(benefit)
                        .font(.small)
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(hintText)
                .font(.tag)
                .foregroundStyle(Color.textTertiary)
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// Right-hand hint, per SPEC §4: schedule for non-daily habits, else the
    /// time if set, else "Anytime".
    private var hintText: String {
        if habit.schedule != .daily {
            return ScheduleLabel.text(for: habit.schedule)
        }
        if let minutes = habit.time {
            return formatTime(minutes)
        }
        return "Anytime"
    }

    private func formatTime(_ minutes: Int) -> String {
        let hour24 = minutes / 60
        let minute = minutes % 60
        let hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24)
        let suffix = hour24 < 12 ? "AM" : "PM"
        return String(format: "%d:%02d %@", hour12, minute, suffix)
    }
}

#if DEBUG
#Preview("Dark") {
    VStack(spacing: 10) {
        ReminderCard(habit: PreviewData.walk)
        ReminderCard(habit: PreviewData.readWeekdays)
        ReminderCard(habit: PreviewData.callFridays)
    }
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    VStack(spacing: 10) {
        ReminderCard(habit: PreviewData.walk)
        ReminderCard(habit: PreviewData.readWeekdays)
        ReminderCard(habit: PreviewData.callFridays)
    }
    .padding()
    .background(Color.appBackground)
    .preferredColorScheme(.light)
}
#endif
