import SwiftUI
import SwiftData

struct HabitsView: View {
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @State private var showSettings = false
    @State private var showAdd = false
    @State private var editingHabit: Habit?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground.ignoresSafeArea()
                content
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showAdd) {
                HabitEditor(mode: .add)
            }
            .sheet(item: $editingHabit) { habit in
                HabitEditor(mode: .edit(habit))
            }
        }
    }

    @ViewBuilder private var content: some View {
        if habits.isEmpty {
            VStack(alignment: .leading, spacing: 32) {
                header
                EmptyHabitsState { showAdd = true }
                Spacer()
            }
            .padding(.top, Spacing.screenTop)
            .padding(.horizontal, Spacing.screenSide)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, Spacing.screenSide)
                    .padding(.top, Spacing.screenTop)
                    .padding(.bottom, 32)
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(habits) { habit in
                            Button {
                                editingHabit = habit
                            } label: {
                                HabitRow(habit: habit)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, Spacing.screenSide)
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 4) {
            Text("Habits")
                .font(.screenTitle)
                .foregroundStyle(Color.textPrimary)
            Spacer()
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Settings")

            Button {
                showAdd = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.textPrimary)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Add a habit")
            .padding(.trailing, -8)
        }
    }
}

private struct EmptyHabitsState: View {
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.textTertiary)
                Text("Add your first habit")
                    .font(.bodyText)
                    .foregroundStyle(Color.textSecondary)
            }
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Dark with habits") {
    HabitsView()
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.dark)
}

#Preview("Light with habits") {
    HabitsView()
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.light)
}

#Preview("Empty state") {
    HabitsView()
        .modelContainer(PreviewData.container(prefill: false))
        .preferredColorScheme(.dark)
}
#endif
