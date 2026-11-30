import Foundation
import SwiftData

/// Single reader for anything developer-only. Production code anywhere in the
/// app should go through `DevTools.isTestModeOn`; in Release builds it is
/// hard-coded to `false`, so the whole dev switch disappears with the build.
///
/// CLAUDE.md "Dev mode and Live mode" and SPEC §4 "Developer tools".
enum DevTools {
    /// Visible in both builds because `@AppStorage` in views needs a string
    /// literal; the semantic check still goes through `isTestModeOn`, which
    /// ignores the stored value in Release.
    static let testModeKey = "YouPlus.testMode.v1"

    static var isTestModeOn: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: testModeKey)
        #else
        return false
        #endif
    }
}

#if DEBUG
extension DevTools {
    struct DeleteLastResult: Equatable {
        let count: Int
        /// Day the deleted answers were for (start-of-day), or nil if there
        /// were no answers to delete.
        let day: Date?
    }

    /// Deletes every answer for the most recent day that has any. Returns the
    /// count and that day; empty store → count 0, day nil.
    @discardableResult
    static func deleteLastCheckIn(
        context: ModelContext,
        calendar: Calendar = .current
    ) -> DeleteLastResult {
        let answers = (try? context.fetch(FetchDescriptor<Answer>())) ?? []
        guard !answers.isEmpty else { return DeleteLastResult(count: 0, day: nil) }
        let days = Set(answers.map { calendar.startOfDay(for: $0.day) })
        guard let latest = days.max() else { return DeleteLastResult(count: 0, day: nil) }
        let toDelete = answers.filter { calendar.startOfDay(for: $0.day) == latest }
        for a in toDelete { context.delete(a) }
        try? context.save()
        return DeleteLastResult(count: toDelete.count, day: latest)
    }

    /// Deletes every answer. Returns the number deleted.
    @discardableResult
    static func deleteAllCheckIns(context: ModelContext) -> Int {
        let answers = (try? context.fetch(FetchDescriptor<Answer>())) ?? []
        let n = answers.count
        for a in answers { context.delete(a) }
        try? context.save()
        return n
    }
}
#endif
