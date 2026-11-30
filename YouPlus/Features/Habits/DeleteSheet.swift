import SwiftUI
import SwiftData

struct DeleteSheet: View {
    let habit: Habit
    let onDelete: () -> Void
    let onPause: () -> Void
    let onCancel: () -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var historyCount: Int = 0

    var body: some View {
        ZStack {
            Color.surfaceRaised.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                Text("Delete \u{201C}\(habit.name)\u{201D}?")
                    .font(AppFont.display(24))
                    .foregroundStyle(Color.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(bodyText)
                    .font(AppFont.body(15))
                    .foregroundStyle(Color.textSecondary)
                    .lineSpacing(3)
                    .padding(.top, 10)

                PauseNote()
                    .padding(.top, 20)

                Button(role: .destructive) { onDelete() } label: {
                    Text("Delete habit")
                        .font(AppFont.body(16, weight: .semibold))
                        .foregroundStyle(Color.onDid)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(Color.missed, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 28)

                Button { onPause() } label: {
                    Text(habit.pausedAt == nil ? "Pause instead" : "Already paused")
                        .font(AppFont.body(16, weight: .semibold))
                        .foregroundStyle(Color.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .overlay(Capsule().stroke(Color.border, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
                .disabled(habit.pausedAt != nil)
                .padding(.top, 10)

                Button { onCancel() } label: {
                    Text("Cancel")
                        .font(AppFont.body(15))
                        .foregroundStyle(Color.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
                .padding(.top, 6)
            }
            .padding(.horizontal, 28)
            .padding(.top, 28)
            .padding(.bottom, 24)
        }
        .task {
            historyCount = HabitActions.historyCount(for: habit, in: modelContext)
        }
    }

    private var bodyText: String {
        let nights: String
        switch historyCount {
        case 0:  nights = "no nights"
        case 1:  nights = "1 night"
        default: nights = "\(historyCount) nights"
        }
        return "It leaves Today and your nightly check-in, and its \(nights) of history are deleted. This can\u{2019}t be undone."
    }
}

private struct PauseNote: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "pause.fill")
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(Color.textSecondary)
                .padding(.top, 2)
            Text("Need a break instead? Pausing stops the reminder and keeps every night you\u{2019}ve done.")
                .font(AppFont.body(14))
                .foregroundStyle(Color.textSecondary)
                .lineSpacing(2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

#if DEBUG
#Preview("Dark") {
    let container = PreviewData.container(prefill: true)
    let habit = try! container.mainContext.fetch(
        FetchDescriptor<Habit>(predicate: #Predicate { $0.name == "Read 20 minutes" })
    ).first!
    return DeleteSheet(
        habit: habit,
        onDelete: {},
        onPause: {},
        onCancel: {}
    )
    .modelContainer(container)
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    let container = PreviewData.container(prefill: true)
    let habit = try! container.mainContext.fetch(
        FetchDescriptor<Habit>(predicate: #Predicate { $0.name == "Read 20 minutes" })
    ).first!
    return DeleteSheet(
        habit: habit,
        onDelete: {},
        onPause: {},
        onCancel: {}
    )
    .modelContainer(container)
    .preferredColorScheme(.light)
}
#endif
