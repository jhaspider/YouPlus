import SwiftUI
import SwiftData
import UserNotifications

@main
struct YouPlusApp: App {
    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [Habit.self, Answer.self, AppSettings.self])
    }
}
