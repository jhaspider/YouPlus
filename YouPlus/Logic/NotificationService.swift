import Foundation
import Observation
import UserNotifications

/// Owns the iOS notification side: permission state, 7-day scheduling of both
/// the morning heads-up and the evening check-in, cleaning up stale requests.
/// UI call sites go through `ReminderCoordinator`.
@MainActor
@Observable
final class NotificationService {
    static let shared = NotificationService()
    private init() {}

    private let askedDefaultsKey = "YouPlus.hasRequestedNotificationPermission.v1"
    static let morningPrefix = "youplus.morning"
    static let eveningPrefix = "youplus.evening"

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

    /// Cancel pending reminders and schedule morning + evening reminders for
    /// the next `days` days on which at least one habit is due (SPEC §3
    /// "Notifications"). Morning is skipped when the switch is off; both are
    /// skipped if their fire time is already in the past.
    func reschedule(
        habits: [Habit],
        checkInTime: Int,
        morningOn: Bool,
        morningTime: Int,
        morningOverride: String? = nil,
        eveningOverride: String? = nil,
        overrideDay: Date? = nil,
        now: Date = .now,
        days: Int = 7,
        calendar: Calendar = .current
    ) async {
        await refreshAuthorizationStatus()
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let staleIDs = pending
            .filter {
                $0.identifier.hasPrefix(Self.morningPrefix)
                    || $0.identifier.hasPrefix(Self.eveningPrefix)
            }
            .map(\.identifier)
        if !staleIDs.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: staleIDs)
        }

        guard authorizationStatus == .authorized || authorizationStatus == .provisional else {
            return
        }

        let dueDays = ReminderPlanner.daysWithAnyHabitDue(
            habits, from: now, days: days, calendar: calendar
        )
        let dateFormatter = Self.dayIdentifierFormatter

        let overrideDayStart = overrideDay.map { calendar.startOfDay(for: $0) }

        for day in dueDays {
            let dueHabits = TodayFilter.habitsDueToday(habits, on: day, calendar: calendar)
            guard !dueHabits.isEmpty else { continue }
            let count = dueHabits.count
            let dayStart = calendar.startOfDay(for: day)
            let useOverride = overrideDayStart == dayStart

            // Evening — always scheduled per SPEC §3 (the main reminder).
            let eveningBody = (useOverride ? eveningOverride : nil)
                ?? ReminderPlanner.eveningBody(dueCount: count)
            await scheduleIfFuture(
                identifier: "\(Self.eveningPrefix).\(dateFormatter.string(from: day))",
                body: eveningBody,
                day: day,
                minutesOfDay: checkInTime,
                now: now,
                calendar: calendar,
                center: center
            )

            // Morning — only when the user wants the heads-up.
            if morningOn {
                let morningBody = (useOverride ? morningOverride : nil)
                    ?? ReminderPlanner.morningBody(
                        dueCount: count, habitNames: dueHabits.map(\.name)
                    )
                await scheduleIfFuture(
                    identifier: "\(Self.morningPrefix).\(dateFormatter.string(from: day))",
                    body: morningBody,
                    day: day,
                    minutesOfDay: morningTime,
                    now: now,
                    calendar: calendar,
                    center: center
                )
            }
        }
    }

    /// Fires both notifications 5 seconds from now, so the Developer-tools
    /// row can preview what the lock screen looks like without waiting until
    /// 8 am / 9:30 pm.
    func sendTestNotifications(
        habits: [Habit],
        morningOffsetSeconds: TimeInterval = 5,
        eveningOffsetSeconds: TimeInterval = 7
    ) async {
        await refreshAuthorizationStatus()
        guard authorizationStatus == .authorized || authorizationStatus == .provisional else {
            return
        }
        let center = UNUserNotificationCenter.current()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        let dueHabits = TodayFilter.habitsDueToday(habits, on: today, calendar: calendar)
        let names: [String] = dueHabits.isEmpty
            ? ["Walk", "Water", "Read"]
            : dueHabits.map(\.name)
        let count = dueHabits.isEmpty ? names.count : dueHabits.count

        let morning = makeContent(
            body: ReminderPlanner.morningBody(dueCount: count, habitNames: names)
        )
        morning.categoryIdentifier = Self.morningPrefix
        let evening = makeContent(
            body: ReminderPlanner.eveningBody(dueCount: count)
        )
        evening.categoryIdentifier = Self.eveningPrefix

        let morningReq = UNNotificationRequest(
            identifier: "youplus.test.morning.\(UUID().uuidString)",
            content: morning,
            trigger: UNTimeIntervalNotificationTrigger(
                timeInterval: max(1, morningOffsetSeconds), repeats: false
            )
        )
        let eveningReq = UNNotificationRequest(
            identifier: "youplus.test.evening.\(UUID().uuidString)",
            content: evening,
            trigger: UNTimeIntervalNotificationTrigger(
                timeInterval: max(1, eveningOffsetSeconds), repeats: false
            )
        )
        try? await center.add(morningReq)
        try? await center.add(eveningReq)
    }

    // MARK: - internals

    private func scheduleIfFuture(
        identifier: String,
        body: String,
        day: Date,
        minutesOfDay: Int,
        now: Date,
        calendar: Calendar,
        center: UNUserNotificationCenter
    ) async {
        var comps = calendar.dateComponents([.year, .month, .day], from: day)
        comps.hour = minutesOfDay / 60
        comps.minute = minutesOfDay % 60
        guard let fireDate = calendar.date(from: comps), fireDate > now else { return }

        let content = makeContent(body: body)
        content.categoryIdentifier = identifier.hasPrefix(Self.morningPrefix)
            ? Self.morningPrefix
            : Self.eveningPrefix

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(
            identifier: identifier, content: content, trigger: trigger
        )
        try? await center.add(request)
    }

    private func makeContent(body: String) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "You+"
        content.body = body
        content.sound = .default
        return content
    }

    private static let dayIdentifierFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
}
