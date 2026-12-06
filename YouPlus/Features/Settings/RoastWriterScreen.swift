import SwiftUI

/// SPEC §8 Roast writer screen: two text fields for the Claude and GIPHY API
/// keys, saved to the Keychain only (SPEC §2, CLAUDE.md "Stack"). A Save
/// button writes both and runs a test call against Anthropic. The status
/// line below the fields reflects the last test result.
///
/// No keys appear in code, a test, Info.plist, or an export file — the only
/// place they live is the Keychain, typed in by the user here.
struct RoastWriterScreen: View {
    @Environment(\.dismiss) private var dismiss

    @State private var claudeKey: String = ""
    @State private var giphyKey: String = ""
    @State private var status: Status = .unknown
    @State private var testing: Bool = false
    @State private var hasLoadedFromKeychain = false

    private let roastClient: RoastClient
    private let hasClaudeKeyLookup: () -> Bool

    enum Status: Equatable {
        case unknown
        case saving
        case connected
        case notConnected
    }

    init(
        roastClient: RoastClient = .shared,
        hasClaudeKeyLookup: @escaping () -> Bool = { KeychainStore.hasValue(for: .claudeAPIKey) }
    ) {
        self.roastClient = roastClient
        self.hasClaudeKeyLookup = hasClaudeKeyLookup
    }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    title
                        .padding(.top, Spacing.screenTop)
                    description
                        .padding(.top, 8)
                    keyField(
                        label: "Claude API key",
                        hint: "From console.anthropic.com. Used for the roast writer.",
                        value: $claudeKey
                    )
                    .padding(.top, 28)
                    keyField(
                        label: "GIPHY API key",
                        hint: "From developers.giphy.com. Used only when GIFs are on.",
                        value: $giphyKey
                    )
                    .padding(.top, 24)

                    saveButton
                        .padding(.top, 28)

                    statusLine
                        .padding(.top, 12)

                    privacy
                        .padding(.top, 24)
                }
                .padding(.horizontal, Spacing.screenSide)
                .padding(.bottom, 40)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .task {
            if !hasLoadedFromKeychain {
                claudeKey = KeychainStore.get(.claudeAPIKey) ?? ""
                giphyKey = KeychainStore.get(.giphyAPIKey) ?? ""
                status = hasClaudeKeyLookup() ? .connected : .notConnected
                hasLoadedFromKeychain = true
            }
        }
    }

    // MARK: - subviews

    private var title: some View {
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
            .accessibilityLabel("Back to Settings")
            .padding(.leading, -12)

            Text("Roast writer")
                .font(.screenTitle)
                .foregroundStyle(Color.textPrimary)
            Spacer()
        }
    }

    private var description: some View {
        Text("Paste your own keys. They live in the Keychain on this phone. No key, no commit, no plist.")
            .font(AppFont.body(14))
            .foregroundStyle(Color.textSecondary)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func keyField(label: String, hint: String, value: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.small)
                .foregroundStyle(Color.textTertiary)
            SecureField("", text: value, prompt: Text("Paste here").foregroundStyle(Color.textTertiary.opacity(0.7)))
                .font(AppFont.body(16))
                .foregroundStyle(Color.textPrimary)
                .textFieldStyle(.plain)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.vertical, 12)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(Color.border)
                        .frame(height: 1.5)
                }
            Text(hint)
                .font(.small)
                .foregroundStyle(Color.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var saveButton: some View {
        Button {
            save()
        } label: {
            HStack(spacing: 8) {
                if testing {
                    ProgressView().progressViewStyle(.circular).tint(Color.onDid)
                }
                Text(testing ? "Testing…" : "Save and test")
                    .font(AppFont.body(16, weight: .semibold))
                    .foregroundStyle(Color.onDid)
            }
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Color.did, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(testing || trimmedClaude.isEmpty)
        .opacity(testing || trimmedClaude.isEmpty ? 0.5 : 1)
    }

    private var statusLine: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(statusDotColor)
                .frame(width: 8, height: 8)
            Text(statusText)
                .font(.small)
                .foregroundStyle(statusTextColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var privacy: some View {
        Text("Roasts your habits, never you. Habit names and answers are sent to the AI to write them; nothing else leaves your phone. No connection? You get built-in roasts.")
            .font(.small)
            .foregroundStyle(Color.textTertiary)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - computed status

    private var statusDotColor: Color {
        switch status {
        case .connected: return Color.did
        case .notConnected: return Color.warning
        case .saving: return Color.textTertiary
        case .unknown: return Color.textTertiary
        }
    }

    private var statusTextColor: Color {
        switch status {
        case .connected: return Color.did
        default: return Color.textTertiary
        }
    }

    private var statusText: String {
        switch status {
        case .connected: return "Claude · connected"
        case .notConnected: return "Not connected · using built-in roasts"
        case .saving: return "Saving…"
        case .unknown: return "Not tested yet"
        }
    }

    private var trimmedClaude: String {
        claudeKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedGiphy: String {
        giphyKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - save action

    private func save() {
        testing = true
        status = .saving
        // Trim inputs and write to Keychain immediately, whether or not the
        // test call succeeds. The user can leave the screen; keys persist.
        try? KeychainStore.set(trimmedClaude, for: .claudeAPIKey)
        try? KeychainStore.set(
            trimmedGiphy.isEmpty ? nil : trimmedGiphy, for: .giphyAPIKey
        )
        Task {
            let ok = await roastClient.testConnection()
            await MainActor.run {
                status = ok ? .connected : .notConnected
                testing = false
            }
        }
    }
}

#if DEBUG
#Preview("Dark") {
    NavigationStack { RoastWriterScreen() }
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    NavigationStack { RoastWriterScreen() }
        .preferredColorScheme(.light)
}
#endif
