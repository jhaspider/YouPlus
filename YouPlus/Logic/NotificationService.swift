import Foundation
import Observation
import UserNotifications

/// Owns the iOS notification side: permission state, 14-day scheduling,
/// cleaning up stale requests. UI call sites go through `ReminderCoordinator`.
@MainActor
@Observable
final class NotificationService {
    static let shared = NotificationService()
    private init() {}

    private let askedDefaultsKey = "YouPlus.hasRequestedNotificationPermission.v1"
    private let identifierPrefix = "youplus.checkin"

    private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    /// Pull the current iOS authorization state into `authorizationStatus`.
    /// Settings watches this value to decide whether to show the "off" line.
    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    /// First habit save triggers the system permission alert. After that
    /// the flag stays set forever — iOS won't re-prompt anyway.
    func requestPermissionIfNeeded() async {
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: askedDefaultsKey) {
            await refreshAuthorizationStatus()
            return
        }
        defaults.set(true, forKey: askedDefaultsKey)
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        await refreshAuthorizationStatus()
    }

    /// Cancel pending reminders and schedule the next `days` days' worth of
    /// days that have at least one habit due, at `checkInTime` each day.
    func reschedule(
        habits: [Habit],
        checkInTime: Int,
        now: Date = .now,
        days: Int = 14,
        calendar: Calendar = .current
    ) async {
        await refreshAuthorizationStatus()
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let staleIDs = pending.filter { $0.identifier.hasPrefix(identifierPrefix) }.map(\.identifier)
        if !staleIDs.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: staleIDs)
        }

        guard authorizationStatus == .authorized || authorizationStatus == .provisional else {
            return
        }

        let dueDays = ReminderPlanner.daysWithAnyHabitDue(
            habits, from: now, days: days, calendar: calendar
        )
        let hour = checkInTime / 60
        let minute = checkInTime % 60
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        for day in dueDays {
            let count = ReminderPlanner.dueCount(on: day, habits: habits, calendar: calendar)
            guard count > 0 else { continue }
            var comps = calendar.dateComponents([.year, .month, .day], from: day)
            comps.hour = hour
            comps.minute = minute
            guard let fireDate = calendar.date(from: comps), fireDate > now else { continue }

            let content = UNMutableNotificationContent()
            content.title = "You+"
            content.body = ReminderPlanner.notificationBody(dueCount: count)
            content.sound = .default
            content.categoryIdentifier = identifierPrefix

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(
                identifier: "\(identifierPrefix).\(formatter.string(from: day))",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }
}
