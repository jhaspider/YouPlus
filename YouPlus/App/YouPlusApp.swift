import SwiftUI
import SwiftData

@main
struct YouPlusApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [Habit.self, Answer.self, AppSettings.self])
    }
}
