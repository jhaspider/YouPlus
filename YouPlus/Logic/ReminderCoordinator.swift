import Foundation
import SwiftData

/// Thin bridge between the UI and `NotificationService`: fetches the
/// current habits and check-in time from SwiftData, then reschedules.
/// Call this after any mutation that affects which days are due.
@MainActor
enum ReminderCoordinator {
    static func rescheduleFromContext(_ context: ModelContext, now: Date = .now) async {
        let habits = (try? context.fetch(FetchDescriptor<Habit>())) ?? []
        let settings = (try? context.fetch(FetchDescriptor<AppSettings>()))?.first
        let checkInTime = settings?.checkInTime ?? (21 * 60 + 30)
        await NotificationService.shared.reschedule(
            habits: habits,
            checkInTime: checkInTime,
            now: now
        )
    }
}
