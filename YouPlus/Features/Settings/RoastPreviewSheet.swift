#if DEBUG
import SwiftUI
import SwiftData

/// SPEC §4 "Developer tools" · Roast preview. Pick a level, make one real
/// request against Claude with the current data, and show the raw JSON
/// reply so the prompt can be tuned. Debug builds only.
struct RoastPreviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query private var answers: [Answer]

    @State private var level: RoastLevel = .spicy
    @State private var status: Status = .idle
    @State private var rawReply: String = ""

    enum Status: Equatable {
        case idle, fetching
        case ok, failed(String)
    }

    /// Dedicated client for the developer preview: a much longer timeout
    /// than the 4 s cap used on the live check-in path (there's no fallback
    /// here — we want to see what Claude actually returns, however slow).
    private let previewClient = RoastClient(
        session: RoastClient.defaultSession(timeout: 30)
    )

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    levelPicker
                    runButton
                    statusLine
                    replyBox
                }
                .padding(.horizontal, Spacing.screenSide)
                .padding(.top, Spacing.screenTop)
                .padding(.bottom, 40)
            }
        }
    }

    // MARK: - subviews

    private var header: some View {
        HStack(spacing: 4) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .padding(.leading, -12)

            Text("Roast preview")
                .font(.screenTitle)
                .foregroundStyle(Color.textPrimary)
            Spacer()
        }
    }

    private var levelPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Level")
                .font(.small)
                .foregroundStyle(Color.textTertiary)
            RoastLevelPicker(level: $level)
        }
    }

    private var runButton: some View {
        Button {
            run()
        } label: {
            HStack(spacing: 8) {
                if status == .fetching {
                    ProgressView().progressViewStyle(.circular).tint(Color.onDid)
                }
                Text(status == .fetching ? "Calling Claude…" : "Generate")
                    .font(AppFont.body(16, weight: .semibold))
                    .foregroundStyle(Color.onDid)
            }
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Color.did, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(status == .fetching || !KeychainStore.hasValue(for: .claudeAPIKey))
        .opacity(status == .fetching || !KeychainStore.hasValue(for: .claudeAPIKey) ? 0.5 : 1)
    }

    @ViewBuilder
    private var statusLine: some View {
        switch status {
        case .idle:
            if !KeychainStore.hasValue(for: .claudeAPIKey) {
                Text("Add a Claude key in Settings → Roast writer to try this.")
                    .font(.small)
                    .foregroundStyle(Color.warning)
            }
        case .fetching:
            Text("Calling Claude with the current data…")
                .font(.small)
                .foregroundStyle(Color.textTertiary)
        case .ok:
            Text("Success")
                .font(.small)
                .foregroundStyle(Color.did)
        case .failed(let message):
            Text(message)
                .font(.small)
                .foregroundStyle(Color.warning)
        }
    }

    @ViewBuilder
    private var replyBox: some View {
        if !rawReply.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Raw reply")
                    .font(.small)
                    .foregroundStyle(Color.textTertiary)
                Text(rawReply)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(Color.textPrimary)
                    .textSelection(.enabled)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
    }

    // MARK: - run

    private func run() {
        status = .fetching
        rawReply = ""
        let now = Date()
        let calendar = Calendar.current
        let tonightDue = TodayFilter.habitsDueToday(habits, on: now, calendar: calendar).count
        let tonightDid = answers.filter {
            calendar.startOfDay(for: $0.day) == calendar.startOfDay(for: now) && $0.value == .did
        }.count
        let input = RoastWriter.buildInput(
            level: level, habits: habits, answers: answers,
            tonightDid: tonightDid, tonightDue: tonightDue,
            now: now, calendar: calendar
        )
        Task {
            let result = await previewClient.fetch(input: input)
            await MainActor.run {
                switch result {
                case .success(let reply):
                    rawReply = reply.encode() ?? ""
                    status = .ok
                case .failure(.malformedReply(let snippet)):
                    rawReply = snippet
                    status = .failed("Reply didn't parse — showing raw text.")
                case .failure(let error):
                    rawReply = ""
                    status = .failed(describe(error))
                }
            }
        }
    }

    private func describe(_ error: RoastClient.Failure) -> String {
        switch error {
        case .missingKey: return "No Claude key in Keychain."
        case .timeout: return "Timed out after 30 s."
        case .http(let code): return "HTTP \(code)."
        case .transport(let message): return "Transport: \(message)"
        case .malformedReply: return "Reply didn't contain parseable JSON."
        }
    }
}

#Preview("Dark") {
    RoastPreviewSheet()
        .modelContainer(PreviewData.container(prefill: true))
        .preferredColorScheme(.dark)
}
#endif
