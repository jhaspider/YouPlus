import SwiftUI

struct HabitRow: View {
    let habit: Habit

    var body: some View {
        HStack(spacing: 16) {
            Circle()
                .fill(habit.color.color)
                .frame(width: 8, height: 8)
                .accessibilityHidden(true)

            Text(habit.name)
                .font(.bodyText)
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(trailingLabel)
                .font(.small)
                .foregroundStyle(Color.textTertiary)
                .lineLimit(1)

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.textTertiary.opacity(0.6))
                .accessibilityHidden(true)
        }
        .frame(minHeight: 56)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Edit \(habit.name)")
    }

    private var trailingLabel: String {
        habit.pausedAt != nil ? "Paused" : ScheduleLabel.text(for: habit.schedule)
    }
}

#if DEBUG
#Preview("Light") {
    List {
        HabitRow(habit: PreviewData.walk)
        HabitRow(habit: PreviewData.readWeekdays)
        HabitRow(habit: PreviewData.callFridays)
        HabitRow(habit: PreviewData.monthly)
        HabitRow(habit: PreviewData.paused)
    }
    .listStyle(.plain)
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    List {
        HabitRow(habit: PreviewData.walk)
        HabitRow(habit: PreviewData.readWeekdays)
        HabitRow(habit: PreviewData.callFridays)
        HabitRow(habit: PreviewData.monthly)
        HabitRow(habit: PreviewData.paused)
    }
    .listStyle(.plain)
    .preferredColorScheme(.dark)
}
#endif
