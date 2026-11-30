import Foundation
import UserNotifications

/// Posted when the user taps one of our reminder notifications — RootView
/// observes it and switches to Today.
extension Notification.Name {
    static let youPlusCheckinTapped = Notification.Name("YouPlusCheckinTapped")
    /// Posted by DayDoneView's Done button so RootView switches to Progress.
    static let youPlusGoToProgress = Notification.Name("YouPlusGoToProgress")
}

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()
    private override init() { super.init() }

    // Tap on banner / notification centre.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        NotificationCenter.default.post(name: .youPlusCheckinTapped, object: nil)
        completionHandler()
    }

    // Banner while the app is foregrounded.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
