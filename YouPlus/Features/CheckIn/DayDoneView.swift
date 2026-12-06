import SwiftUI
import SwiftData

/// SPEC §4 "Day done" · design `09-day-done.dc.html`.
///
/// Small Did/due ring sits on the left; the headline + subline sit beside it.
/// Below: the Roast card (hidden when Roast mode is off) with the level tag,
/// a built-in roast filled with real numbers, "Roast me harder" and Share.
/// Under that, an outlined "Where you're headed" row with the plain
/// projection. Done → Progress. "Change an answer" → Change an answer.
struct DayDoneView: View {
    let didCount: Int
    let total: Int
    /// Optional live reply from the Claude roast writer. When present it
    /// supplies headline / roast / projection; otherwise everything comes
    /// from the built-in `DayDoneMessage`, `RoastLines`, `Projection.plainLine`.
    var reply: RoastReply? = nil
    let onDone: () -> Void
    let onChangeAnswer: () -> Void

    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query private var answers: [Answer]
    @Query private var settingsList: [AppSettings]

    @State private var currentLevel: RoastLevel = .spicy
    @State private var seedBump: Int = 0
    @State private var shareItems: ShareItems?
    @State private var gifData: Data?
    @State private var gifAttribution: String?

    private var builtInMessage: DayDoneMessage {
        DayDoneMessage.make(did: didCount, total: total)
    }

    private var headline: String {
        reply?.headline ?? builtInMessage.headline
    }

    private var subline: String {
        // Keep the built-in subline — SPEC §4 has it independent of roast.
        builtInMessage.subline
    }

    private var roastLevel: RoastLevel {
        settingsList.first?.roastLevel ?? .spicy
    }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    topRow
                        .padding(.top, 16)
                    if roastLevel.isOn {
                        RoastCard(
                            level: currentLevel,
                            roastLine: roastLine,
                            gifData: gifData,
                            gifAttribution: gifAttribution,
                            isKindSwitch: kindSwitchActive,
                            onRoastHarder: roastHarder,
                            onShare: share
                        )
                    }
                    WhereYouAreHeadedRow(projectionLine: projectionLine)
                }
                .padding(.horizontal, Spacing.screenSide)
                .padding(.bottom, 100) // clear the buttons
            }
            VStack(spacing: 4) {
                Spacer()
                doneButton
                changeAnswerButton
            }
            .padding(.horizontal, Spacing.screenSide)
            .padding(.bottom, 20)
        }
        .onAppear { currentLevel = roastLevel.isOn ? roastLevel : .spicy }
        .onChange(of: reply?.gifQuery, initial: true) { _, query in
            loadGIFIfPossible(query: query)
        }
        .sheet(item: $shareItems) { items in
            ShareSheet(items: items.values)
        }
    }

    // MARK: - GIF loading

    /// SPEC §8: search a GIF service with `reply.gifQuery`, rating G only.
    /// Silent no-op when GIFs are off, no GIPHY key, no reply, or anything
    /// fails — the roast card renders fine without a GIF.
    private func loadGIFIfPossible(query: String?) {
        guard let query, !query.isEmpty else {
            gifData = nil
            gifAttribution = nil
            return
        }
        let settings = settingsList.first
        let gifsOn = settings?.isRoastGIFsOn ?? true
        guard gifsOn, KeychainStore.hasValue(for: .giphyAPIKey) else {
            gifData = nil
            gifAttribution = nil
            return
        }
        Task { @MainActor in
            let result = await GifClient.shared.search(query: query)
            guard case .success(let gif) = result else { return }
            // Use URLSession.shared so URLCache.shared caches the file across
            // runs (SPEC §8 "Cache the file"). 4 s is plenty for a GIF blob.
            var request = URLRequest(url: gif.animatedURL)
            request.timeoutInterval = 4
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse,
                      (200..<300).contains(http.statusCode) else { return }
                self.gifData = data
                self.gifAttribution = gif.attribution
            } catch {
                return
            }
        }
    }

    // MARK: - top row

    private var topRow: some View {
        HStack(alignment: .center, spacing: 16) {
            ring
            VStack(alignment: .leading, spacing: 4) {
                Text(headline)
                    .font(AppFont.display(28))
                    .foregroundStyle(Color.textPrimary)
                Text(subline)
                    .font(AppFont.body(14))
                    .foregroundStyle(Color.textSecondary)
            }
            Spacer()
        }
    }

    private var ring: some View {
        ZStack {
            Circle()
                .stroke(Color.track, lineWidth: 8)
                .frame(width: 72, height: 72)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(Color.did, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .frame(width: 72, height: 72)
                .rotationEffect(.degrees(-90))

            Text("\(didCount)/\(max(total, 1))")
                .font(AppFont.display(19))
                .foregroundStyle(Color.textPrimary)
                .accessibilityHidden(true)
        }
        .accessibilityElement()
        .accessibilityLabel("\(didCount) of \(total) done today")
    }

    private var progress: CGFloat {
        guard total > 0 else { return 0 }
        return max(0, min(1, CGFloat(didCount) / CGFloat(total)))
    }

    // MARK: - buttons

    private var doneButton: some View {
        Button(action: onDone) {
            Text("Done")
                .font(AppFont.body(16, weight: .semibold))
                .foregroundStyle(Color.onDid)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 54)
                .background(Color.did, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Done, go to Progress")
    }

    private var changeAnswerButton: some View {
        Button("Change an answer", action: onChangeAnswer)
            .font(AppFont.body(15))
            .foregroundStyle(Color.textSecondary)
            .frame(minHeight: 44)
    }

    // MARK: - roast line

    private var roastContext: RoastLines.Context {
        RoastContextBuilder.make(
            habits: habits, answers: answers,
            tonightDid: didCount, tonightDue: total
        )
    }

    private var kindSwitchActive: Bool {
        KindSwitch.shouldApply(
            today: .now,
            tonightDid: didCount, tonightDue: total,
            history: kindSwitchHistory()
        )
    }

    private var roastLine: String {
        if kindSwitchActive {
            return RoastLines.kindLine(seed: daySeed() + seedBump)
        }
        // The live Claude reply (if any) stays stable across "Roast me harder"
        // taps; seed bumps rotate the local fallback pool.
        if let reply, seedBump == 0 { return reply.roast }
        return RoastLines.pick(
            level: currentLevel,
            context: roastContext,
            seed: daySeed() + seedBump
        )
    }

    private var projectionLine: String {
        if let reply { return reply.projection }
        return Projection.plainLine(
            summary: Projection.summary(habits: habits, answers: answers)
        )
    }

    // MARK: - actions

    private func roastHarder() {
        let hardened = currentLevel.hardener
        if hardened != currentLevel {
            currentLevel = hardened
        } else {
            // Already at Savage — rotate within the same level.
            seedBump += 1
        }
    }

    private func share() {
        // SPEC §4 "Day done": "share sheet with the roast text, plus the GIF
        // if any". Writes the GIF bytes to a temp .gif so the OS share
        // extension (Messages, Photos, etc.) treats it as an animated file.
        var items: [Any] = [roastLine]
        if let gifData {
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("youplus-roast-\(UUID().uuidString).gif")
            if (try? gifData.write(to: url, options: .atomic)) != nil {
                items.append(url)
            }
        }
        shareItems = ShareItems(values: items)
    }

    // MARK: - helpers

    private struct ShareItems: Identifiable {
        let id = UUID()
        let values: [Any]
    }

    private func daySeed() -> Int {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: .now) ?? 1
        return day
    }

    /// Builds `KindSwitch.Night` records from the past 14 answered days
    /// (excluding tonight) so the "rough run" and "first night back" rules
    /// can fire with real data.
    private func kindSwitchHistory() -> [KindSwitch.Night] {
        let calendar = Calendar.current
        let tonightStart = calendar.startOfDay(for: .now)
        var grouped: [Date: [Answer]] = [:]
        for answer in answers {
            let day = calendar.startOfDay(for: answer.day)
            guard day < tonightStart else { continue }
            grouped[day, default: []].append(answer)
        }
        return grouped.map { day, nightAnswers in
            let didCount = nightAnswers.filter { $0.value == .did }.count
            let dueCount = nightAnswers.count
            return KindSwitch.Night(day: day, didCount: didCount, totalDue: dueCount)
        }
    }
}

#if DEBUG
#Preview("Solid · Dark") {
    DayDoneView(didCount: 3, total: 5, onDone: {}, onChangeAnswer: {})
        .modelContainer(PreviewData.populatedContainer())
        .preferredColorScheme(.dark)
}

#Preview("Perfect · Light") {
    DayDoneView(didCount: 5, total: 5, onDone: {}, onChangeAnswer: {})
        .modelContainer(PreviewData.populatedContainer())
        .preferredColorScheme(.light)
}

#Preview("Logged · Dark") {
    DayDoneView(didCount: 1, total: 4, onDone: {}, onChangeAnswer: {})
        .modelContainer(PreviewData.populatedContainer())
        .preferredColorScheme(.dark)
}
#endif
