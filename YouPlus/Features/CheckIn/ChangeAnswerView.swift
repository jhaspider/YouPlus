import SwiftUI
import SwiftData

/// SPEC §4 "Change an answer" · design `09a-change-answer.dc.html`.
/// Tap Missed / Did to flip tonight's answers; rows change the Warning-colour
/// "edited" tag; the button reads **Done** until something changes then
/// becomes **Save**.
struct ChangeAnswerView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Habit.sortOrder) private var allHabits: [Habit]
    @Query private var allAnswers: [Answer]

    /// The day being edited (start-of-day). Defaults to today at init.
    private let day: Date

    /// Original answer per habit, snapshotted when the sheet opens.
    @State private var original: [UUID: AnswerValue] = [:]
    /// Live draft the user is tapping on.
    @State private var draft: [UUID: AnswerValue] = [:]
    @State private var didLoad = false

    init(day: Date = .now) {
        self.day = Calendar.current.startOfDay(for: day)
    }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                    .padding(.horizontal, Spacing.screenSide)
                    .padding(.top, 8)

                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(dueHabits, id: \.id) { habit in
                            row(for: habit)
                            Divider().overlay(Color.surface)
                        }
                    }
                    .padding(.horizontal, Spacing.screenSide)
                    .padding(.top, 24)
                }

                Text("You can edit tonight's answers until noon tomorrow.")
                    .font(.small)
                    .foregroundStyle(Color.textTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Spacing.screenSide)
                    .padding(.bottom, 12)

                saveOrDoneButton
                    .padding(.horizontal, Spacing.screenSide)
                    .padding(.bottom, 20)
            }
        }
        .onAppear { if !didLoad { loadSnapshot() } }
    }

    // MARK: - header

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Color.textSecondary)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
                .padding(.leading, -12)
                Spacer()
            }
            HStack(alignment: .firstTextBaseline) {
                Text("Tonight")
                    .font(.screenTitle)
                    .foregroundStyle(Color.textPrimary)
                Spacer()
                Text(score)
                    .font(AppFont.display(20))
                    .foregroundStyle(Color.did)
                    .accessibilityLabel(score + " done")
            }
            Text("Tap to flip an answer.")
                .font(.small)
                .foregroundStyle(Color.textSecondary)
        }
    }

    // MARK: - rows

    private func row(for habit: Habit) -> some View {
        let isChanged = draft[habit.id] != original[habit.id]
        return HStack(spacing: 14) {
            HStack(spacing: 8) {
                Text(habit.name)
                    .font(.bodyText)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                if isChanged {
                    Text("edited")
                        .font(.tag)
                        .foregroundStyle(Color.warning)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            MissedDidSwitch(
                value: draft[habit.id],
                onMissed: { set(habit.id, .missed) },
                onDid: { set(habit.id, .did) }
            )
        }
        .frame(minHeight: 64)
    }

    // MARK: - button

    private var saveOrDoneButton: some View {
        let dirty = isDirty
        return Button {
            if dirty { persistDraft() }
            dismiss()
        } label: {
            Text(dirty ? "Save" : "Done")
                .font(AppFont.body(16, weight: .semibold))
                .frame(maxWidth: .infinity)
                .frame(minHeight: 54)
                .foregroundStyle(dirty ? Color.onDid : Color.textPrimary)
                .background(
                    dirty
                        ? AnyShapeStyle(Color.did)
                        : AnyShapeStyle(Color.clear)
                )
                .overlay(
                    Capsule().stroke(dirty ? Color.clear : Color.border, lineWidth: 1.5)
                )
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - state helpers

    private var dueHabits: [Habit] {
        TodayFilter.habitsDueToday(allHabits, on: day)
    }

    private var answersForDay: [Answer] {
        let start = Calendar.current.startOfDay(for: day)
        return allAnswers.filter { Calendar.current.startOfDay(for: $0.day) == start }
    }

    private var score: String {
        let did = draft.values.filter { $0 == .did }.count
        return "\(did) of \(dueHabits.count)"
    }

    private var isDirty: Bool {
        draft != original
    }

    private func set(_ habitId: UUID, _ value: AnswerValue) {
        draft[habitId] = value
    }

    private func loadSnapshot() {
        var snapshot: [UUID: AnswerValue] = [:]
        for a in answersForDay {
            snapshot[a.habitId] = a.value
        }
        original = snapshot
        draft = snapshot
        didLoad = true
    }

    // MARK: - persistence

    private func persistDraft() {
        for habit in dueHabits {
            let id = habit.id
            let before = original[id]
            let after = draft[id]
            guard before != after else { continue }
            guard let after else { continue } // the row only lets you set a value
            if let existing = fetchAnswer(habitId: id) {
                existing.value = after
                existing.editedAt = .now
            } else {
                modelContext.insert(Answer(habitId: id, day: day, value: after))
            }
        }
        try? modelContext.save()
    }

    private func fetchAnswer(habitId: UUID) -> Answer? {
        let dayStart = day
        var descriptor = FetchDescriptor<Answer>(
            predicate: #Predicate { $0.habitId == habitId && $0.day == dayStart }
        )
        descriptor.fetchLimit = 1
        return (try? modelContext.fetch(descriptor))?.first
    }
}

// MARK: - Missed / Did segmented switch

private struct MissedDidSwitch: View {
    let value: AnswerValue?
    let onMissed: () -> Void
    let onDid: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            pill(label: "Missed", selected: value == .missed, kind: .missed, action: onMissed)
            pill(label: "Did", selected: value == .did, kind: .did, action: onDid)
        }
        .padding(3)
        .background(Color.surface, in: Capsule())
    }

    private enum Kind { case missed, did }

    private func pill(label: String, selected: Bool, kind: Kind, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(AppFont.body(13, weight: .semibold))
                .foregroundStyle(textColor(selected: selected, kind: kind))
                .padding(.horizontal, 14)
                .frame(minWidth: 76, minHeight: 38)
                .background(backgroundColor(selected: selected, kind: kind), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func textColor(selected: Bool, kind: Kind) -> Color {
        guard selected else { return Color.textTertiary }
        switch kind {
        case .did: return Color.onDid
        case .missed: return Color.onDid
        }
    }

    private func backgroundColor(selected: Bool, kind: Kind) -> Color {
        guard selected else { return Color.clear }
        switch kind {
        case .did: return Color.did
        case .missed: return Color.missed
        }
    }
}

#if DEBUG
#Preview("Dark") {
    ChangeAnswerView()
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    ChangeAnswerView()
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.light)
}
#endif
