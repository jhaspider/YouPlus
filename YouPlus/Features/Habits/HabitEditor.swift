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
    /// Nil means "Today" (the Starts chip default). Otherwise the user picked
    /// a specific future day.
    @State private var startDate: Date? = nil
    @State private var asksAbout: AsksAbout = .sameDay

    // Sheets
    @State private var showDelete = false
    @State private var showStartPicker = false

    // Snapshot of the original values to detect "dirty" when editing a paused habit.
    @State private var originalSnapshot: Snapshot?

    private struct Snapshot: Equatable {
        var name: String
        var schedule: Schedule
        var time: Int?
        var asksAbout: AsksAbout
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
                    if editingHabit == nil {
                        startsSection
                            .padding(.top, 36)
                    }
                    asksAboutSection
                        .padding(.top, 36)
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
        .sheet(isPresented: $showStartPicker) {
            StartDateSheet(
                initialDate: startDate ?? Calendar.current.date(
                    byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: .now)
                ) ?? .now,
                onCancel: { showStartPicker = false },
                onPick: { picked in
                    startDate = Calendar.current.startOfDay(for: picked)
                    showStartPicker = false
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(32)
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

    // SPEC §4 "Add a habit": Starts chips — Today (default) and Later…
    // Later… opens the start-date sheet; after a pick the chip reads the date.
    private var startsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Starts")
                .font(.small)
                .foregroundStyle(Color.textTertiary)
            HStack(spacing: 8) {
                chip(
                    label: "Today",
                    icon: nil,
                    isOn: startDate == nil
                ) {
                    startDate = nil
                }
                chip(
                    label: laterChipLabel,
                    icon: "calendar",
                    isOn: startDate != nil
                ) {
                    showStartPicker = true
                }
            }
        }
    }

    private var laterChipLabel: String {
        guard let startDate else { return "Later…" }
        return chipDateLabel(for: startDate)
    }

    private func chipDateLabel(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEE d MMM"
        return formatter.string(from: date)
    }

    @ViewBuilder
    private func chip(
        label: String, icon: String?, isOn: Bool, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .regular))
                }
                Text(label)
                    .font(AppFont.body(14, weight: .medium))
            }
            .foregroundStyle(isOn ? Color.appBackground : Color.textPrimary)
            .padding(.horizontal, 16)
            .frame(minHeight: Spacing.chipHeight)
            .background(
                Capsule().fill(isOn ? Color.textPrimary : Color.clear)
            )
            .overlay(
                Capsule().stroke(isOn ? Color.textPrimary : Color.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // SPEC §4 "Add a habit": Ask about chips with "Tonight we'll ask: '{askQ}'"
    // preview underneath. Editable in Edit mode too (change applies from
    // tomorrow per SPEC §3 "Editing a habit").
    private var asksAboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ask about")
                .font(.small)
                .foregroundStyle(Color.textTertiary)
            HStack(spacing: 8) {
                chip(label: "That day", icon: nil, isOn: asksAbout == .sameDay) {
                    asksAbout = .sameDay
                }
                chip(label: "The day before", icon: nil, isOn: asksAbout == .previousDay) {
                    asksAbout = .previousDay
                }
            }
            questionPreview
                .padding(.top, 2)
        }
    }

    private var questionPreview: some View {
        let askQ = previewQuestion()
        return (
            Text("Tonight we'll ask: ")
                .foregroundStyle(Color.textTertiary)
            + Text("“\(askQ)”")
                .foregroundStyle(Color.textSecondary)
        )
        .font(.small)
        .lineSpacing(2)
    }

    private func previewQuestion() -> String {
        let trimmed = trimmedName
        let verb = trimmed.isEmpty ? "do it" : lowercasedFirst(trimmed)
        let suffix = asksAbout == .previousDay ? "yesterday?" : "today?"
        return "Did you \(verb) \(suffix)"
    }

    private func lowercasedFirst(_ s: String) -> String {
        guard let first = s.first else { return s }
        return String(first).lowercased() + s.dropFirst()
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
            time: timeMinutes,
            asksAbout: asksAbout
        )
    }

    private var saveLabel: String {
        guard let habit = editingHabit else { return "Save" }
        if habit.pausedAt != nil && !isDirty { return "Resume" }
        return "Save changes"
    }

    private func loadFromMode() {
        guard case .edit(let habit) = mode else {
            originalSnapshot = Snapshot(
                name: "", schedule: .daily, time: nil, asksAbout: .sameDay
            )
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
        asksAbout = habit.asksAbout
        originalSnapshot = Snapshot(
            name: habit.name,
            schedule: habit.schedule,
            time: habit.time,
            asksAbout: habit.asksAbout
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
                startDate: startDate,
                asksAbout: asksAbout,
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
            habit.asksAbout = asksAbout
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
        // Count upcoming dates from the effective start date: the chosen
        // Later… day for a new habit, or the habit's existing start when
        // editing. ScheduleRules.isDue won't match before that day.
        let effectiveStart: Date = {
            if let habit = editingHabit { return habit.effectiveStartDate }
            return startDate ?? .now
        }()
        let searchFrom = max(Date.now, effectiveStart)
        let dates = NextDates.upcoming(
            schedule: currentSchedule,
            createdAt: effectiveStart,
            from: searchFrom,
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

/// SPEC §4 "Add a habit": bottom sheet with a month calendar for the Later…
/// start-date chip (design `07c-add-habit-start-date.dc.html`). Past days and
/// today are dimmed and disabled; the picked day fills in the Did colour.
struct StartDateSheet: View {
    let initialDate: Date
    let onCancel: () -> Void
    let onPick: (Date) -> Void

    @State private var monthAnchor: Date
    @State private var picked: Date

    private let calendar: Calendar

    init(
        initialDate: Date,
        calendar: Calendar = .current,
        onCancel: @escaping () -> Void,
        onPick: @escaping (Date) -> Void
    ) {
        var cal = calendar
        cal.firstWeekday = 2 // Monday — matches the design.
        self.calendar = cal
        let anchor = cal.date(
            from: cal.dateComponents([.year, .month], from: initialDate)
        ) ?? initialDate
        _monthAnchor = State(initialValue: anchor)
        _picked = State(initialValue: cal.startOfDay(for: initialDate))
        self.initialDate = initialDate
        self.onCancel = onCancel
        self.onPick = onPick
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("When should it start?")
                .font(AppFont.display(22))
                .foregroundStyle(Color.textPrimary)
                .padding(.top, 18)

            monthHeader
                .padding(.top, 16)

            weekdayHeader
                .padding(.top, 6)

            monthGrid
                .padding(.top, 6)

            Spacer(minLength: 16)

            HStack(spacing: 10) {
                Button(action: onCancel) {
                    Text("Cancel")
                        .font(AppFont.body(16, weight: .semibold))
                        .foregroundStyle(Color.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .overlay(Capsule().stroke(Color.border, lineWidth: 1.5))
                }
                .buttonStyle(.plain)

                Button {
                    onPick(picked)
                } label: {
                    Text("Start \(shortLabel(for: picked))")
                        .font(AppFont.body(16, weight: .semibold))
                        .foregroundStyle(Color.onDid)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Color.did, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(!canConfirm)
                .opacity(canConfirm ? 1 : 0.35)
            }
            .padding(.bottom, 24)
        }
        .padding(.horizontal, 22)
        .background(Color.appBackground.ignoresSafeArea())
    }

    private var monthHeader: some View {
        HStack {
            Button {
                shiftMonth(-1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(canGoBack ? Color.textPrimary : Color.textTertiary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .disabled(!canGoBack)
            .accessibilityLabel("Previous month")

            Spacer()

            Text(monthLabel)
                .font(AppFont.body(16, weight: .semibold))
                .foregroundStyle(Color.textPrimary)

            Spacer()

            Button {
                shiftMonth(1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.textPrimary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Next month")
        }
    }

    private var weekdayHeader: some View {
        HStack(spacing: 2) {
            ForEach(["M", "T", "W", "T", "F", "S", "S"], id: \.self) { letter in
                Text(letter)
                    .font(AppFont.body(12, weight: .semibold))
                    .foregroundStyle(Color.textTertiary)
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    private var monthGrid: some View {
        let cells = buildMonthCells()
        return LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7),
            spacing: 2
        ) {
            ForEach(cells.indices, id: \.self) { idx in
                cell(cells[idx])
            }
        }
    }

    @ViewBuilder
    private func cell(_ day: DayCell) -> some View {
        if let date = day.date {
            let isPicked = calendar.isDate(date, inSameDayAs: picked)
            let selectable = day.isSelectable
            Button {
                picked = date
            } label: {
                Text("\(calendar.component(.day, from: date))")
                    .font(AppFont.body(15, weight: isPicked ? .bold : .medium))
                    .foregroundStyle(cellTextColor(isPicked: isPicked, selectable: selectable))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(
                        Circle()
                            .fill(isPicked ? Color.did : Color.clear)
                            .frame(width: 40, height: 40)
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!selectable)
            .accessibilityLabel(fullLabel(for: date, selectable: selectable))
        } else {
            Color.clear.frame(minHeight: 44)
        }
    }

    private func cellTextColor(isPicked: Bool, selectable: Bool) -> Color {
        if isPicked { return Color.onDid }
        return selectable ? Color.textPrimary : Color.textTertiary.opacity(0.6)
    }

    // MARK: - calendar helpers

    private struct DayCell {
        let date: Date?
        let isSelectable: Bool
    }

    /// Only "tomorrow onward" is selectable per SPEC: past days and today are dimmed.
    private var earliestSelectable: Date {
        calendar.date(
            byAdding: .day, value: 1, to: calendar.startOfDay(for: .now)
        ) ?? .now
    }

    private var canConfirm: Bool {
        picked >= earliestSelectable
    }

    private var canGoBack: Bool {
        guard let currentMonth = calendar.date(
            from: calendar.dateComponents([.year, .month], from: .now)
        ) else { return true }
        return monthAnchor > currentMonth
    }

    private var monthLabel: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: monthAnchor)
    }

    private func shiftMonth(_ delta: Int) {
        if let shifted = calendar.date(byAdding: .month, value: delta, to: monthAnchor) {
            monthAnchor = shifted
        }
    }

    private func buildMonthCells() -> [DayCell] {
        guard let range = calendar.range(of: .day, in: .month, for: monthAnchor),
              let firstOfMonth = calendar.date(
                from: calendar.dateComponents([.year, .month], from: monthAnchor)
              )
        else { return [] }

        // Monday = 2 in Gregorian; convert weekday to leading-blank count.
        let leading = (calendar.component(.weekday, from: firstOfMonth) + 7 - calendar.firstWeekday) % 7

        var cells: [DayCell] = Array(repeating: DayCell(date: nil, isSelectable: false), count: leading)
        for day in range {
            guard let date = calendar.date(
                byAdding: .day, value: day - 1, to: firstOfMonth
            ) else { continue }
            let dayStart = calendar.startOfDay(for: date)
            cells.append(DayCell(date: dayStart, isSelectable: dayStart >= earliestSelectable))
        }
        return cells
    }

    private func shortLabel(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEE d MMM"
        return formatter.string(from: date)
    }

    private func fullLabel(for date: Date, selectable: Bool) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEEE d MMMM"
        let base = formatter.string(from: date)
        return selectable ? base : "\(base), not available"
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

#Preview("Start date sheet · Dark") {
    StartDateSheet(
        initialDate: Calendar.current.date(byAdding: .day, value: 2, to: .now) ?? .now,
        onCancel: {},
        onPick: { _ in }
    )
    .preferredColorScheme(.dark)
}

#Preview("Start date sheet · Light") {
    StartDateSheet(
        initialDate: Calendar.current.date(byAdding: .day, value: 2, to: .now) ?? .now,
        onCancel: {},
        onPick: { _ in }
    )
    .preferredColorScheme(.light)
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
