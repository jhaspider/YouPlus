import SwiftUI
import SwiftData

enum HabitEditorMode {
    case add
    case edit(Habit)
}

struct HabitEditor: View {
    let mode: HabitEditorMode

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Habit.sortOrder) private var existingHabits: [Habit]

    // Editable state
    @State private var name: String = ""
    @State private var kind: FrequencyKind = .daily
    @State private var weeklyDays: Set<Weekday> = []
    @State private var everyN: Int = 3
    @State private var monthlyDay: Int = Calendar.current.component(.day, from: .now)
    @State private var yearlyMonth: Int = Calendar.current.component(.month, from: .now)
    @State private var yearlyDay: Int = Calendar.current.component(.day, from: .now)
    @State private var timeMinutes: Int? = nil

    // Delete sheet
    @State private var showDelete = false

    // Snapshot of the original values to detect "dirty" when editing a paused habit.
    @State private var originalSnapshot: Snapshot?

    private struct Snapshot: Equatable {
        var name: String
        var schedule: Schedule
        var time: Int?
    }

    private var editingHabit: Habit? {
        if case .edit(let habit) = mode { return habit }
        return nil
    }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    closeButton
                    nameField
                        .padding(.top, 28)
                    frequencySection
                        .padding(.top, 44)
                    optionalControl
                    timeSection
                        .padding(.top, 40)
                    nextLine
                        .padding(.top, 28)
                    if editingHabit != nil {
                        editSubline
                            .padding(.top, 10)
                    }
                    saveButton
                        .padding(.top, 48)
                    if editingHabit != nil {
                        deleteLink
                            .padding(.top, 8)
                    }
                }
                .padding(.horizontal, Spacing.screenSide)
                .padding(.top, Spacing.screenTop)
                .padding(.bottom, 40)
            }
        }
        .sheet(isPresented: $showDelete) {
            if let habit = editingHabit {
                DeleteSheet(
                    habit: habit,
                    onDelete: {
                        do {
                            try HabitActions.delete(habit, in: modelContext)
                            Task { await ReminderCoordinator.rescheduleFromContext(modelContext) }
                            showDelete = false
                            dismiss()
                        } catch {}
                    },
                    onPause: {
                        try? HabitActions.pause(habit, in: modelContext)
                        Task { await ReminderCoordinator.rescheduleFromContext(modelContext) }
                        showDelete = false
                        dismiss()
                    },
                    onCancel: { showDelete = false }
                )
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(32)
            }
        }
        .task { loadFromMode() }
    }

    // MARK: - subviews

    private var closeButton: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.textSecondary)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close")
        .padding(.leading, -12)
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(editingHabit == nil ? "New habit" : "Habit")
                .font(.small)
                .foregroundStyle(Color.textTertiary)
            TextField("", text: $name, prompt: Text("What do you want to do?").foregroundStyle(Color.textTertiary.opacity(0.7)))
                .font(AppFont.display(26))
                .foregroundStyle(Color.textPrimary)
                .textFieldStyle(.plain)
                .padding(.vertical, 10)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(Color.border)
                        .frame(height: 1.5)
                }
                .submitLabel(.done)
        }
    }

    private var frequencySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How often")
                .font(.small)
                .foregroundStyle(Color.textTertiary)
            FrequencyChips(selection: $kind)
        }
    }

    @ViewBuilder private var optionalControl: some View {
        switch kind {
        case .weekly:
            WeekdayCircles(selected: $weeklyDays)
                .padding(.top, 28)
        case .everyNDays:
            EveryNStepper(value: $everyN, range: 2...30)
                .padding(.top, 28)
        case .daily, .weekdays, .monthly, .yearly:
            EmptyView()
        }
    }

    private var timeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Text("Time")
                    .font(.small)
                    .foregroundStyle(Color.textTertiary)
                Text("· optional")
                    .font(.small)
                    .foregroundStyle(Color.textTertiary.opacity(0.6))
            }
            HabitTimeField(minutesSinceMidnight: $timeMinutes)
        }
    }

    private var nextLine: some View {
        Text(buildNextLine())
            .font(AppFont.body(14))
            .foregroundStyle(Color.textSecondary)
    }

    private var editSubline: some View {
        Text("Changes start tomorrow. Past nights stay as they were.")
            .font(.small)
            .foregroundStyle(Color.textTertiary)
            .lineSpacing(2)
    }

    private var saveButton: some View {
        Button {
            save()
        } label: {
            Text(saveLabel)
                .font(AppFont.body(16, weight: .semibold))
                .foregroundStyle(Color.onDid)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Color.did, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!canSave)
        .opacity(canSave ? 1 : 0.35)
    }

    private var deleteLink: some View {
        Button {
            showDelete = true
        } label: {
            Text("Delete habit")
                .font(AppFont.body(15, weight: .medium))
                .foregroundStyle(Color.missed)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.plain)
    }

    // MARK: - logic

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var currentSchedule: Schedule {
        switch kind {
        case .daily:      return .daily
        case .weekdays:   return .weekdays
        case .weekly:     return .weekly(weeklyDays.sorted { $0.rawValue < $1.rawValue })
        case .monthly:    return .monthly(monthlyDay)
        case .yearly:     return .yearly(month: yearlyMonth, day: yearlyDay)
        case .everyNDays: return .everyNDays(everyN)
        }
    }

    private var scheduleIsValid: Bool {
        switch kind {
        case .weekly: return !weeklyDays.isEmpty
        default:      return true
        }
    }

    private var canSave: Bool {
        guard !trimmedName.isEmpty, scheduleIsValid else { return false }
        if let habit = editingHabit, habit.pausedAt != nil, !isDirty {
            // Paused habit with no changes → the primary button is Resume, which is always enabled.
            return true
        }
        return true
    }

    private var isDirty: Bool {
        guard let snapshot = originalSnapshot else { return true }
        return snapshot != Snapshot(
            name: trimmedName,
            schedule: currentSchedule,
            time: timeMinutes
        )
    }

    private var saveLabel: String {
        guard let habit = editingHabit else { return "Save" }
        if habit.pausedAt != nil && !isDirty { return "Resume" }
        return "Save changes"
    }

    private func loadFromMode() {
        guard case .edit(let habit) = mode else {
            originalSnapshot = Snapshot(name: "", schedule: .daily, time: nil)
            return
        }
        name = habit.name
        switch habit.schedule {
        case .daily:
            kind = .daily
        case .weekdays:
            kind = .weekdays
        case .weekly(let days):
            kind = .weekly
            weeklyDays = Set(days)
        case .monthly(let day):
            kind = .monthly
            monthlyDay = day
        case .yearly(let month, let day):
            kind = .yearly
            yearlyMonth = month
            yearlyDay = day
        case .everyNDays(let n):
            kind = .everyNDays
            everyN = n
        }
        timeMinutes = habit.time
        originalSnapshot = Snapshot(
            name: habit.name,
            schedule: habit.schedule,
            time: habit.time
        )
    }

    private func save() {
        let finalName = trimmedName
        guard !finalName.isEmpty, scheduleIsValid else { return }

        switch mode {
        case .add:
            let existingColors = existingHabits.map(\.color)
            let choice = IconPicker.pick(for: finalName, existingColors: existingColors)
            let nextOrder = (existingHabits.map(\.sortOrder).max() ?? -1) + 1
            let habit = Habit(
                name: finalName,
                icon: choice.icon,
                color: choice.color,
                benefit: choice.benefit,
                question: choice.question,
                schedule: currentSchedule,
                time: timeMinutes,
                createdAt: .now,
                pausedAt: nil,
                sortOrder: nextOrder
            )
            modelContext.insert(habit)
            try? modelContext.save()

        case .edit(let habit):
            if habit.pausedAt != nil && !isDirty {
                try? HabitActions.resume(habit, in: modelContext)
                Task { await ReminderCoordinator.rescheduleFromContext(modelContext) }
                dismiss()
                return
            }
            habit.name = finalName
            habit.schedule = currentSchedule
            habit.time = timeMinutes
            if habit.pausedAt != nil { habit.pausedAt = nil }
            try? modelContext.save()
        }
        Task {
            await NotificationService.shared.requestPermissionIfNeeded()
            await ReminderCoordinator.rescheduleFromContext(modelContext)
        }
        dismiss()
    }

    private func buildNextLine() -> String {
        guard scheduleIsValid else { return "Pick a day" }
        let createdAt = editingHabit?.createdAt ?? .now
        let dates = NextDates.upcoming(
            schedule: currentSchedule,
            createdAt: createdAt,
            from: .now,
            count: 2
        )
        guard let first = dates.first else { return "Pick a day" }
        var line = "Next: \(relativeLabel(for: first))"
        if let minutes = timeMinutes {
            line += " at \(timeLabel(for: minutes))"
        }
        if dates.count > 1 {
            line += ", then \(relativeLabel(for: dates[1]))"
        }
        return line
    }

    private func relativeLabel(for date: Date) -> String {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        let target = cal.startOfDay(for: date)
        let diff = cal.dateComponents([.day], from: today, to: target).day ?? 0
        if diff == 0 { return "today" }
        if diff == 1 { return "tomorrow" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEE d MMM"
        return formatter.string(from: date)
    }

    private func timeLabel(for minutes: Int) -> String {
        let hour24 = minutes / 60
        let minute = minutes % 60
        let hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24)
        let suffix = hour24 < 12 ? "AM" : "PM"
        return String(format: "%d:%02d %@", hour12, minute, suffix)
    }
}

#if DEBUG
#Preview("Add · Dark") {
    HabitEditor(mode: .add)
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.dark)
}

#Preview("Add · Light") {
    HabitEditor(mode: .add)
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.light)
}

#Preview("Edit · Dark") {
    PreviewHost(prefill: true, kind: .readWeekdays, scheme: .dark)
}

#Preview("Edit paused · Dark") {
    PreviewHost(prefill: true, kind: .paused, scheme: .dark)
}

private struct PreviewHost: View {
    let prefill: Bool
    let kind: PreviewKind
    let scheme: ColorScheme

    enum PreviewKind { case readWeekdays, paused }

    var body: some View {
        let container = PreviewData.container(prefill: prefill)
        let descriptor: FetchDescriptor<Habit> = {
            let name: String = kind == .readWeekdays ? "Read 20 minutes" : "Meditate"
            var d = FetchDescriptor<Habit>(predicate: #Predicate { $0.name == name })
            d.fetchLimit = 1
            return d
        }()
        let habit = try! container.mainContext.fetch(descriptor).first!
        return HabitEditor(mode: .edit(habit))
            .modelContainer(container)
            .preferredColorScheme(scheme)
    }
}
#endif
