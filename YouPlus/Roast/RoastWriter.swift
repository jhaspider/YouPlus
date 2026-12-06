import Foundation
import SwiftData

/// Glue between a just-finished check-in and the Claude roast writer. Fires
/// one request, caches the reply on `AppSettings` for same-day reuse by
/// Progress, stages tomorrow's morning + evening notification overrides, and
/// reschedules reminders so the new texts land on the lock screen.
/// Everything is best-effort; any failure keeps the built-in fallbacks.
@MainActor
enum RoastWriter {
    static func afterCheckIn(
        habits: [Habit],
        answers: [Answer],
        tonightDid: Int,
        tonightDue: Int,
        context: ModelContext,
        now: Date = .now,
        calendar: Calendar = .current,
        client: RoastClient = .shared
    ) async -> RoastReply? {
        let settings = resolveSettings(context: context)
        guard settings.roastLevel.isOn else { return nil }
        guard KeychainStore.hasValue(for: .claudeAPIKey) else { return nil }

        let input = buildInput(
            level: settings.roastLevel,
            habits: habits,
            answers: answers,
            tonightDid: tonightDid,
            tonightDue: tonightDue,
            now: now,
            calendar: calendar
        )

        let result = await client.fetch(input: input)
        guard case .success(let reply) = result else { return nil }

        apply(reply: reply, to: settings, now: now, calendar: calendar)
        try? context.save()
        await ReminderCoordinator.rescheduleFromContext(context, now: now)
        return reply
    }

    /// Build the numbers-only `RoastPrompt.Input` from habits + answers. Uses
    /// `ProgressMath.perHabit` so the 14-day counts match what Progress and
    /// RoastLines already use.
    static func buildInput(
        level: RoastLevel,
        habits: [Habit],
        answers: [Answer],
        tonightDid: Int,
        tonightDue: Int,
        now: Date,
        calendar: Calendar
    ) -> RoastPrompt.Input {
        let habitStats: [RoastPrompt.Input.HabitStats] = habits.map { habit in
            let data = ProgressMath.perHabit(
                habit: habit, answers: answers, today: now, calendar: calendar
            )
            let dueDays = data.outcomes.count
            let didDays = data.outcomes.lazy.filter { $0 == .did }.count
            return RoastPrompt.Input.HabitStats(
                name: habit.name, did14: didDays, due14: dueDays
            )
        }
        return RoastPrompt.Input(
            level: level,
            regionCode: Locale.current.identifier,
            tonightDid: tonightDid,
            tonightDue: tonightDue,
            habits: habitStats
        )
    }

    /// Writes the reply's fields back into `AppSettings`:
    /// - `latestRoastReplyJSON` + `latestRoastReplyDay` for Progress reuse.
    /// - `pendingMorningOverride` + `pendingEveningOverride` for tomorrow,
    ///   with `pendingOverrideDay` set to tomorrow's start-of-day.
    static func apply(
        reply: RoastReply, to settings: AppSettings,
        now: Date, calendar: Calendar
    ) {
        let today = calendar.startOfDay(for: now)
        settings.latestRoastReplyJSON = reply.encode()
        settings.latestRoastReplyDay = today
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) {
            settings.pendingMorningOverride = reply.morning
            settings.pendingEveningOverride = reply.evening
            settings.pendingOverrideDay = tomorrow
        }
    }

    private static func resolveSettings(context: ModelContext) -> AppSettings {
        if let existing = try? context.fetch(FetchDescriptor<AppSettings>()).first {
            return existing
        }
        let fresh = AppSettings()
        context.insert(fresh)
        return fresh
    }
}
