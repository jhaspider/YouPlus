#if DEBUG
import SwiftUI
import SwiftData

/// Debug-only Developer section at the bottom of Settings. SPEC §4
/// "Developer tools". Compiled out of Release builds entirely.
struct DeveloperSection: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Answer.day) private var answers: [Answer]
    @AppStorage(DevTools.testModeKey) private var isTestModeOn = false

    @State private var showDeleteLastConfirm = false
    @State private var showDeleteAllConfirm = false
    @State private var showRoastPreview = false
    @State private var resultMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel(text: "Developer")
                .padding(.bottom, 8)

            Toggle(isOn: $isTestModeOn) {
                Text("Test mode")
                    .font(.bodyText)
                    .foregroundStyle(Color.textPrimary)
            }
            .tint(Color.did)
            .frame(minHeight: 44)
            .onChange(of: isTestModeOn) { _, _ in
                Task { await ReminderCoordinator.rescheduleFromContext(modelContext) }
            }

            Text("Opens the check-in at any time. A TEST badge shows on Today while it's on.")
                .font(.small)
                .foregroundStyle(Color.textTertiary)
                .lineSpacing(2)
                .padding(.top, 4)

            Divider().overlay(Color.track).padding(.top, 16)

            DevRow(
                icon: "bell.badge",
                title: "Send test notifications",
                subtitle: "Fires morning + evening 5 seconds from now",
                subtitleColor: Color.textTertiary
            ) {
                performSendTestNotifications()
            }

            Divider().overlay(Color.track)

            DevRow(
                icon: "flame",
                title: "Roast preview",
                subtitle: KeychainStore.hasValue(for: .claudeAPIKey)
                    ? "Generate a roast from current data"
                    : "Needs a Claude key in Settings → Roast writer",
                subtitleColor: Color.textTertiary
            ) {
                showRoastPreview = true
            }

            Divider().overlay(Color.track)

            DevRow(
                icon: "arrow.counterclockwise",
                title: "Delete last check-in",
                subtitle: lastDaySubtitle,
                subtitleColor: Color.textTertiary
            ) {
                if latestAnswerDay != nil { showDeleteLastConfirm = true }
            }

            Divider().overlay(Color.track)

            DevRow(
                icon: "trash",
                title: "Delete all check-ins",
                subtitle: answers.isEmpty
                    ? "No answers to delete"
                    : "\(answers.count) answers across every night",
                subtitleColor: answers.isEmpty ? Color.textTertiary : Color.missed
            ) {
                if !answers.isEmpty { showDeleteAllConfirm = true }
            }

            Text("Resets answers only. Habits and settings are kept.")
                .font(.small)
                .foregroundStyle(Color.textTertiary)
                .lineSpacing(2)
                .padding(.top, 8)
        }
        .confirmationDialog(
            deleteLastTitle,
            isPresented: $showDeleteLastConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) { performDeleteLast() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Habits stay.")
        }
        .confirmationDialog(
            "Delete all \(answers.count) nights of check-ins?",
            isPresented: $showDeleteAllConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete all", role: .destructive) { performDeleteAll() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Habits stay. This can't be undone.")
        }
        .alert("Done", isPresented: Binding(
            get: { resultMessage != nil },
            set: { if !$0 { resultMessage = nil } }
        )) {
            Button("OK", role: .cancel) { resultMessage = nil }
        } message: {
            Text(resultMessage ?? "")
        }
        .sheet(isPresented: $showRoastPreview) {
            NavigationStack { RoastPreviewSheet() }
        }
    }

    // MARK: - subtitles

    private var latestAnswerDay: Date? {
        let days = Set(answers.map { Calendar.current.startOfDay(for: $0.day) })
        return days.max()
    }

    private var lastDaySubtitle: String {
        guard let day = latestAnswerDay else { return "No answers to delete" }
        return "Most recent: \(Self.dayFormatter.string(from: day))"
    }

    private var deleteLastTitle: String {
        guard let day = latestAnswerDay else { return "Delete last check-in?" }
        return "Delete the check-in for \(Self.dayFormatter.string(from: day))?"
    }

    // MARK: - actions

    private func performDeleteLast() {
        let result = DevTools.deleteLastCheckIn(context: modelContext)
        Task { await ReminderCoordinator.rescheduleFromContext(modelContext) }
        resultMessage = result.count == 0
            ? "No check-in to delete."
            : "Deleted \(result.count) answer\(result.count == 1 ? "" : "s")."
    }

    private func performDeleteAll() {
        let n = DevTools.deleteAllCheckIns(context: modelContext)
        Task { await ReminderCoordinator.rescheduleFromContext(modelContext) }
        resultMessage = n == 0
            ? "No check-ins to delete."
            : "Deleted every answer (\(n))."
    }

    private func performSendTestNotifications() {
        Task {
            await NotificationService.shared.requestPermissionIfNeeded()
            await ReminderCoordinator.sendTestNotificationsFromContext(modelContext)
        }
        resultMessage = "Morning + evening notifications fire in a few seconds."
    }

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "EEE d MMM"
        return f
    }()
}

private struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(AppFont.body(13, weight: .semibold))
            .tracking(0.78)
            .foregroundStyle(Color.textTertiary)
    }
}

private struct DevRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let subtitleColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 20, height: 20)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.bodyText)
                        .foregroundStyle(Color.textPrimary)
                    Text(subtitle)
                        .font(.small)
                        .foregroundStyle(subtitleColor)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.textTertiary.opacity(0.6))
            }
            .frame(minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview("Dark") {
    DeveloperSection()
        .padding()
        .background(Color.appBackground)
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    DeveloperSection()
        .padding()
        .background(Color.appBackground)
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.light)
}
#endif
