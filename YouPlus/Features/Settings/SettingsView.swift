import SwiftUI
import SwiftData
import UIKit
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Query private var settingsList: [AppSettings]
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query(sort: \Answer.answeredAt) private var answers: [Answer]
    @State private var notificationService = NotificationService.shared

    @State private var exportFile: ExportFile?
    @State private var showImporter = false
    @State private var showReplaceConfirm = false
    @State private var pendingImportURL: URL?
    @State private var importError: String?
    @State private var showJustSaved = false
    @State private var claudeKeyPresent: Bool = KeychainStore.hasValue(for: .claudeAPIKey)

    var body: some View {
        let settings = resolvedSettings()
        return ZStack {
            Color.appBackground.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    header
                        .padding(.top, Spacing.screenTop)
                        .padding(.horizontal, Spacing.screenSide)
                    remindersSection(settings: settings)
                        .padding(.top, 32)
                        .padding(.horizontal, Spacing.screenSide)
                    appearanceSection(settings: settings)
                        .padding(.top, 36)
                        .padding(.horizontal, Spacing.screenSide)
                    roastSection(settings: settings)
                        .padding(.top, 36)
                        .padding(.horizontal, Spacing.screenSide)
                    dataSection(settings: settings)
                        .padding(.top, 36)
                        .padding(.horizontal, Spacing.screenSide)
                    #if DEBUG
                    DeveloperSection()
                        .padding(.top, 36)
                        .padding(.horizontal, Spacing.screenSide)
                    #endif
                    Spacer(minLength: 32)
                    footer
                        .padding(.bottom, 8)
                        .padding(.horizontal, Spacing.screenSide)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $exportFile) { file in
            ShareSheet(items: [file.url])
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            handleImportPick(result)
        }
        .confirmationDialog(
            "Replace everything with the imported file?",
            isPresented: $showReplaceConfirm,
            titleVisibility: .visible
        ) {
            Button("Replace", role: .destructive) { performImport() }
            Button("Cancel", role: .cancel) { pendingImportURL = nil }
        } message: {
            Text("Your current habits, nights and settings will be replaced.")
        }
        .alert("Import failed", isPresented: Binding(
            get: { importError != nil },
            set: { if !$0 { importError = nil } }
        )) {
            Button("OK", role: .cancel) { importError = nil }
        } message: {
            Text(importError ?? "")
        }
    }

    private var header: some View {
        HStack(spacing: 4) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back to Habits")
            .padding(.leading, -12)

            Text("Settings")
                .font(.screenTitle)
                .foregroundStyle(Color.textPrimary)
            Spacer()
        }
    }

    private func remindersSection(settings: AppSettings) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel(text: "Reminders")
                .padding(.bottom, 8)

            CheckInTimeRow(
                minutesSinceMidnight: Binding(
                    get: { settings.checkInTime },
                    set: { newValue in
                        settings.checkInTime = newValue
                        rescheduleReminders()
                    }
                )
            )

            Divider().overlay(Color.track)

            Toggle(isOn: Binding(
                get: { settings.isMorningOn },
                set: { newValue in
                    settings.isMorningOn = newValue
                    rescheduleReminders()
                }
            )) {
                Text("Morning heads-up")
                    .font(.bodyText)
                    .foregroundStyle(Color.textPrimary)
            }
            .tint(Color.did)
            .frame(minHeight: 60)

            if settings.isMorningOn {
                Divider().overlay(Color.track)
                MorningTimeRow(
                    minutesSinceMidnight: Binding(
                        get: { settings.morningTime },
                        set: { newValue in
                            settings.morningTime = newValue
                            rescheduleReminders()
                        }
                    )
                )
            }

            if notificationService.authorizationStatus == .denied {
                NotificationsOffLine()
                    .padding(.top, 6)
            }

            Text("Only on days something is due. Weekly and monthly habits show up on their day only.")
                .font(.small)
                .foregroundStyle(Color.textTertiary)
                .lineSpacing(2)
                .padding(.top, 8)
        }
        .task {
            await notificationService.refreshAuthorizationStatus()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await notificationService.refreshAuthorizationStatus() }
            }
        }
    }

    private var roastWriterStatusText: String {
        claudeKeyPresent
            ? "Claude · connected"
            : "Not connected · using built-in roasts"
    }

    private var roastWriterStatusColor: Color {
        claudeKeyPresent ? Color.did : Color.textTertiary
    }

    private func rescheduleReminders() {
        try? modelContext.save()
        Task { await ReminderCoordinator.rescheduleFromContext(modelContext) }
    }

    private func appearanceSection(settings: AppSettings) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel(text: "Appearance")
                .padding(.bottom, 12)
            AppearancePicker(
                appearance: Binding(
                    get: { settings.appearance },
                    set: { settings.appearance = $0 }
                )
            )
            Text(settings.appearance.hintText)
                .font(.small)
                .foregroundStyle(Color.textTertiary)
                .padding(.top, 10)
        }
    }

    private func roastSection(settings: AppSettings) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel(text: "Roast mode")
                .padding(.bottom, 12)
            RoastLevelPicker(
                level: Binding(
                    get: { settings.roastLevel },
                    set: { settings.roastLevel = $0; try? modelContext.save() }
                )
            )
            Text(settings.roastLevel.sampleLine)
                .font(AppFont.body(14))
                .foregroundStyle(Color.textSecondary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)

            Divider().overlay(Color.track).padding(.top, 12)

            Toggle(isOn: Binding(
                get: { settings.isRoastGIFsOn },
                set: { settings.isRoastGIFsOn = $0; try? modelContext.save() }
            )) {
                Text("GIFs with roasts")
                    .font(.bodyText)
                    .foregroundStyle(Color.textPrimary)
            }
            .tint(Color.did)
            .frame(minHeight: 60)
            .disabled(!settings.roastLevel.isOn)
            .opacity(settings.roastLevel.isOn ? 1 : 0.4)

            Divider().overlay(Color.track)

            NavigationLink {
                RoastWriterScreen()
                    .onDisappear {
                        claudeKeyPresent = KeychainStore.hasValue(for: .claudeAPIKey)
                    }
            } label: {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Roast writer")
                            .font(.bodyText)
                            .foregroundStyle(Color.textPrimary)
                        Text(roastWriterStatusText)
                            .font(.small)
                            .foregroundStyle(roastWriterStatusColor)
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
            .accessibilityLabel("Roast writer, \(roastWriterStatusText)")

            Text("Roasts your habits, never you. Habit names and answers are sent to the AI to write them; nothing else leaves your phone. No connection? You get built-in roasts.")
                .font(.small)
                .foregroundStyle(Color.textTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
        }
    }

    private func dataSection(settings: AppSettings) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel(text: "Your data")
                .padding(.bottom, 8)
            DataRow(
                icon: "arrow.up",
                title: "Export data",
                subtitle: exportSubtitle(settings: settings),
                subtitleColor: exportSubtitleColor(settings: settings)
            ) {
                performExport(settings: settings)
            }
            Divider().overlay(Color.track)
            DataRow(
                icon: "arrow.down",
                title: "Import from a file",
                subtitle: nil,
                subtitleColor: nil
            ) {
                showImporter = true
            }
            Text("Your habits live only on this phone. Export once a week and save the file to iCloud Drive.")
                .font(.small)
                .foregroundStyle(Color.textTertiary)
                .lineSpacing(2)
                .padding(.top, 8)
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Image(.launchLogo)
                .resizable()
                .scaledToFit()
                .frame(width: 20, height: 20)
            Text("You+ 1.0")
                .font(.tag)
                .foregroundStyle(Color.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - settings bootstrap

    private func resolvedSettings() -> AppSettings {
        if let s = settingsList.first { return s }
        let fresh = AppSettings()
        modelContext.insert(fresh)
        return fresh
    }

    // MARK: - export line

    private func exportSubtitle(settings: AppSettings) -> String {
        if showJustSaved { return "Saved just now" }
        guard let last = settings.lastExportedAt else { return "Never exported" }
        let days = Calendar.current.dateComponents([.day], from: last, to: .now).day ?? 0
        if days <= 0 { return "Last exported today" }
        if days == 1 { return "Last exported yesterday" }
        return "Last exported \(days) days ago"
    }

    private func exportSubtitleColor(settings: AppSettings) -> Color {
        if showJustSaved { return Color.did }
        guard let last = settings.lastExportedAt else { return Color.warning }
        let days = Calendar.current.dateComponents([.day], from: last, to: .now).day ?? 0
        return days > 7 ? Color.warning : Color.textTertiary
    }

    // MARK: - export action

    private func performExport(settings: AppSettings) {
        do {
            let now = Date()
            let doc = Export.makeDocument(
                habits: habits,
                answers: answers,
                settings: settings,
                exportedAt: now
            )
            let data = try Export.encode(doc)
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(Export.fileName(for: now))
            try data.write(to: url, options: .atomic)
            settings.lastExportedAt = now
            try? modelContext.save()
            showJustSaved = true
            exportFile = ExportFile(url: url)
        } catch {
            importError = "Could not create the export file: \(error.localizedDescription)"
        }
    }

    // MARK: - import action

    private func handleImportPick(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            pendingImportURL = url
            showReplaceConfirm = true
        case .failure(let error):
            importError = error.localizedDescription
        }
    }

    private func performImport() {
        guard let url = pendingImportURL else { return }
        pendingImportURL = nil
        let didStart = url.startAccessingSecurityScopedResource()
        defer { if didStart { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            try Export.applyImport(data, into: modelContext)
            showJustSaved = false
            Task { await ReminderCoordinator.rescheduleFromContext(modelContext) }
        } catch {
            importError = "This doesn't look like a You+ export file."
        }
    }
}

private struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(AppFont.body(13, weight: .semibold))
            .tracking(0.78) // 0.06em × 13pt
            .foregroundStyle(Color.textTertiary)
    }
}

private struct DataRow: View {
    let icon: String
    let title: String
    let subtitle: String?
    let subtitleColor: Color?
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
                    if let subtitle, let subtitleColor {
                        Text(subtitle)
                            .font(.small)
                            .foregroundStyle(subtitleColor)
                    }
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

private struct ExportFile: Identifiable {
    let id = UUID()
    let url: URL
}

#if DEBUG
#Preview("Light") {
    NavigationStack { SettingsView() }
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    NavigationStack { SettingsView() }
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.dark)
}
#endif
