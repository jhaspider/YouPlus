import Foundation
import SwiftData

/// Thin bridge between the UI and `NotificationService`: fetches the current
/// habits and reminder settings from SwiftData, then reschedules. Call this
/// after any mutation that affects which days are due or either reminder's
/// time (SPEC §3 "Notifications").
@MainActor
enum ReminderCoordinator {
    static func rescheduleFromContext(_ context: ModelContext, now: Date = .now) async {
        let habits = (try? context.fetch(FetchDescriptor<Habit>())) ?? []
        let settings = (try? context.fetch(FetchDescriptor<AppSettings>()))?.first
        let checkInTime = settings?.checkInTime ?? (21 * 60 + 30)
        let morningOn = settings?.isMorningOn ?? true
        let morningTime = settings?.morningTime ?? (8 * 60)
        await NotificationService.shared.reschedule(
            habits: habits,
            checkInTime: checkInTime,
            morningOn: morningOn,
            morningTime: morningTime,
            now: now
        )
    }

    /// Developer tools — fire both reminders 5 s from now.
    static func sendTestNotificationsFromContext(_ context: ModelContext) async {
        let habits = (try? context.fetch(FetchDescriptor<Habit>())) ?? []
        await NotificationService.shared.sendTestNotifications(habits: habits)
    }
}
