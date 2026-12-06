import Foundation

/// Built-in roast lines used whenever the Roast writer (Claude API) isn't
/// available — offline, no API key, timeout, or the user set Roast mode
/// to `.off`. SPEC §8: "at least 20 lines per level, each a template
/// filled with the real numbers." Everything here is pure Swift and runs
/// with no internet.
enum RoastLines {

    /// Numbers available to fill the templates. All fields are optional
    /// except tonight's score so an empty-store day still picks a safe line.
    struct Context: Equatable, Sendable {
        /// Tonight's "did" count.
        let didCount: Int
        /// Tonight's due count (0 when nothing was due — caller should skip).
        let totalDue: Int
        /// Habit with the lowest Did rate over the last 14 due days. Nil on
        /// the first-ever night, or when no habit has any misses.
        let worstHabitName: String?
        /// Dids out of 14-day due for `worstHabitName`; zero when nil.
        let worstDid: Int
        let worstDue: Int

        /// 0…100, "did ÷ due" tonight, rounded. 0 when due == 0.
        var tonightPct: Int {
            guard totalDue > 0 else { return 0 }
            return Int((Double(didCount) / Double(totalDue) * 100).rounded())
        }

        /// 0…100, worst habit's 14-day rate.
        var worstPct: Int {
            guard worstDue > 0 else { return 0 }
            return Int((Double(worstDid) / Double(worstDue) * 100).rounded())
        }

        var worstMissed: Int { max(0, worstDue - worstDid) }
    }

    /// Returns the roast line for `level`, filling templates with `context`.
    /// `seed` picks which template rotates in; "Roast me harder" passes a
    /// bumped seed so a second tap gives a different line. `Off` falls back
    /// to the plain-copy Mild pool so Settings previews render.
    static func pick(
        level: RoastLevel,
        context: Context,
        seed: Int = 0
    ) -> String {
        let resolved: RoastLevel = (level == .off) ? .mild : level
        let candidates = pool(for: resolved).filter { template in
            !(template.needsWorst && context.worstHabitName == nil)
        }
        guard !candidates.isEmpty else { return fallback(context: context) }
        let index = ((seed % candidates.count) + candidates.count) % candidates.count
        return render(candidates[index].text, context: context)
    }

    /// Short line shown instead of a roast when the kind switch fires
    /// (SPEC §8: "skip the roast and send a warm line instead").
    static func kindLine(seed: Int = 0) -> String {
        let count = kindLines.count
        let index = ((seed % count) + count) % count
        return kindLines[index]
    }

    /// Plain fallback when no habit has any history yet. Uses tonight-only
    /// numbers so it never prints "{worst}".
    private static func fallback(context: Context) -> String {
        "Tonight: \(context.didCount)/\(context.totalDue). Short and honest."
    }

    // MARK: - template rendering

    private static func render(_ template: String, context: Context) -> String {
        var s = template
        s = s.replacingOccurrences(of: "{worst}", with: context.worstHabitName ?? "your weakest habit")
        s = s.replacingOccurrences(of: "{worstDid}", with: String(context.worstDid))
        s = s.replacingOccurrences(of: "{worstDue}", with: String(context.worstDue))
        s = s.replacingOccurrences(of: "{worstMissed}", with: String(context.worstMissed))
        s = s.replacingOccurrences(of: "{worstPct}", with: String(context.worstPct))
        s = s.replacingOccurrences(of: "{tonightDid}", with: String(context.didCount))
        s = s.replacingOccurrences(of: "{tonightDue}", with: String(context.totalDue))
        s = s.replacingOccurrences(of: "{tonightPct}", with: String(context.tonightPct))
        return s
    }

    // MARK: - template pools

    private struct Template {
        let text: String
        let needsWorst: Bool
    }

    private static func pool(for level: RoastLevel) -> [Template] {
        switch level {
        case .off, .mild: return mildPool
        case .spicy:      return spicyPool
        case .savage:     return savagePool
        }
    }

    // SPEC §8 Mild: gentle teasing. 22 lines, mix of general + worst-habit.
    private static let mildPool: [Template] = [
        Template(text: "Tonight: {tonightDid}/{tonightDue}. A quiet win is still a win.", needsWorst: false),
        Template(text: "{tonightDid}/{tonightDue} tonight. The line's drifting the right way.", needsWorst: false),
        Template(text: "You've been here for the little ones — {tonightDid} of {tonightDue}. Keep going.", needsWorst: false),
        Template(text: "Rest is data too. {tonightDid}/{tonightDue} tonight; tomorrow's a new card.", needsWorst: false),
        Template(text: "{tonightPct}% tonight. Steady beats loud.", needsWorst: false),
        Template(text: "Small night, small lift. {tonightDid} of {tonightDue}.", needsWorst: false),
        Template(text: "{tonightDid}/{tonightDue}. Not fireworks — foundations.", needsWorst: false),
        Template(text: "Tonight came in at {tonightDid}/{tonightDue}. Solid enough.", needsWorst: false),
        Template(text: "Consistency over drama. {tonightDid}/{tonightDue} counted.", needsWorst: false),
        Template(text: "{worst}: {worstDid} of {worstDue}. Your plants are drinking more than you.", needsWorst: true),
        Template(text: "{worst} slipped {worstMissed} times lately. Low stakes — try again tomorrow.", needsWorst: true),
        Template(text: "{worst} is at {worstPct}%. A soft push could tip it up.", needsWorst: true),
        Template(text: "{worst} has been shy — only {worstDid} of {worstDue}. See you tomorrow?", needsWorst: true),
        Template(text: "{worst} missed {worstMissed} nights in the last two weeks. Nothing dramatic.", needsWorst: true),
        Template(text: "{worst} is sitting at {worstPct}% — one more round will nudge it.", needsWorst: true),
        Template(text: "{worst}: {worstDid}/{worstDue}. Small enough to catch up on.", needsWorst: true),
        Template(text: "Gentle reminder: {worst} is {worstPct}% lately. Nothing broken.", needsWorst: true),
        Template(text: "You've been {worstPct}% on {worst}. Let's aim for one more this week.", needsWorst: true),
        Template(text: "{worst} needs a quiet come-back. {worstDid}/{worstDue} this fortnight.", needsWorst: true),
        Template(text: "Steady at {worstPct}% on {worst}. You're closer than you think.", needsWorst: true),
        Template(text: "{worst} has been dozing. {worstDid}/{worstDue}. A kind nudge tomorrow?", needsWorst: true),
        Template(text: "One habit's lagging: {worst} at {worstPct}%. The rest look fine.", needsWorst: true)
    ]

    // SPEC §8 Spicy: cheeky, current slang. 22 lines.
    private static let spicyPool: [Template] = [
        Template(text: "{tonightDid}/{tonightDue} tonight. The algorithm of your life says 'try again'.", needsWorst: false),
        Template(text: "Tonight: {tonightDid}/{tonightDue}. Vibes of 'I tried, kinda'.", needsWorst: false),
        Template(text: "{tonightPct}% tonight. The bare minimum called — it misses you.", needsWorst: false),
        Template(text: "{tonightDid}/{tonightDue}. Half-decent. Half.", needsWorst: false),
        Template(text: "Tonight was {tonightDid}/{tonightDue}. The energy was… present.", needsWorst: false),
        Template(text: "{tonightDid} of {tonightDue}. Receipts don't lie.", needsWorst: false),
        Template(text: "{tonightPct}% tonight. Soft launch of the self-care arc.", needsWorst: false),
        Template(text: "{tonightDid}/{tonightDue}. Your streak app is quietly crying.", needsWorst: false),
        Template(text: "Spicy fact: tonight is {tonightDid}/{tonightDue}. Needs seasoning.", needsWorst: false),
        Template(text: "{worst}: {worstDid} of {worstDue}. Your kidneys just left you on read.", needsWorst: true),
        Template(text: "{worst} is at {worstPct}%. That habit is ghosting you.", needsWorst: true),
        Template(text: "{worstMissed} misses on {worst} in two weeks. Bro, that's a pattern.", needsWorst: true),
        Template(text: "{worst}: {worstDid} of {worstDue}. The plot twist? There isn't one.", needsWorst: true),
        Template(text: "You're coasting at {worstPct}% on {worst}. The brakes are off, friend.", needsWorst: true),
        Template(text: "{worst} saw you coming and left. {worstDid}/{worstDue}.", needsWorst: true),
        Template(text: "{worst} has {worstMissed} misses this fortnight. Ghost town.", needsWorst: true),
        Template(text: "{worstPct}% on {worst}. Your future self is fake-smiling.", needsWorst: true),
        Template(text: "{worst}: {worstDid}/{worstDue}. It's giving 'I'll start Monday'.", needsWorst: true),
        Template(text: "{worst} is on a soft-launch arc. {worstDid}/{worstDue}.", needsWorst: true),
        Template(text: "{worstMissed} misses, {worstDid} dids on {worst}. The scoreboard is salty.", needsWorst: true),
        Template(text: "{worst} at {worstPct}%: buffering… buffering…", needsWorst: true),
        Template(text: "{worst}: {worstDid} of {worstDue}. Not a vibe, a warning.", needsWorst: true)
    ]

    // SPEC §8 Savage: sharper slang, very mild swearing allowed. 22 lines.
    private static let savagePool: [Template] = [
        Template(text: "{tonightDid}/{tonightDue} tonight. Your habit tracker is a crime scene.", needsWorst: false),
        Template(text: "{tonightDid}/{tonightDue}. You logged what, dignity?", needsWorst: false),
        Template(text: "Tonight: {tonightDid}/{tonightDue}. A bold interpretation of 'trying'.", needsWorst: false),
        Template(text: "{tonightDid}/{tonightDue} — the lower half of the leaderboard waves hi.", needsWorst: false),
        Template(text: "{tonightDid}/{tonightDue} tonight. Villain origin story continues.", needsWorst: false),
        Template(text: "You bench-pressed {tonightDid}/{tonightDue}. Vanity metrics only.", needsWorst: false),
        Template(text: "{tonightDid}/{tonightDue}. The intro to the comeback arc, hopefully.", needsWorst: false),
        Template(text: "{tonightPct}% tonight. Even Monday-you is disappointed.", needsWorst: false),
        Template(text: "{tonightDid}/{tonightDue}. We regret to inform you: it's giving.", needsWorst: false),
        Template(text: "{worst}: {worstDid} of {worstDue}. Bestie, you are 60% iced coffee and 40% excuses.", needsWorst: true),
        Template(text: "{worst} is at {worstPct}%. That's not a habit, that's a cameo.", needsWorst: true),
        Template(text: "{worstMissed} misses on {worst}. The audacity.", needsWorst: true),
        Template(text: "{worst}: {worstDid}/{worstDue}. This app is holding you accountable so you don't have to.", needsWorst: true),
        Template(text: "{worst} is at {worstPct}%. Even the chart is embarrassed for you.", needsWorst: true),
        Template(text: "{worstMissed} misses this fortnight on {worst}. Not a streak, a rebrand.", needsWorst: true),
        Template(text: "{worst}: {worstDid} of {worstDue}. We'd sugarcoat it but we're also on a budget.", needsWorst: true),
        Template(text: "{worstPct}% on {worst}. Call it art, maybe someone'll buy it.", needsWorst: true),
        Template(text: "{worst}'s {worstMissed} misses have their own podcast now.", needsWorst: true),
        Template(text: "{worst}: {worstDid} of {worstDue}. Receipt printer is weeping.", needsWorst: true),
        Template(text: "{worst} is in {worstPct}% condition. Collector's item at this point.", needsWorst: true),
        Template(text: "{worstMissed} misses, {worstDid} dids on {worst}. We regret to inform you: it's giving.", needsWorst: true),
        Template(text: "{worst} at {worstPct}% — the unauthorised biography writes itself.", needsWorst: true)
    ]

    // SPEC §8 kind switch lines.
    private static let kindLines: [String] = [
        "Welcome back. One card at a time.",
        "No commentary tonight — just glad you opened the app.",
        "Short night, soft landing. Back tomorrow?",
        "A rough patch is data too. We'll steady out.",
        "A break is a break. See you tomorrow.",
        "Three light nights, one steady breath. Keep showing up."
    ]
}
