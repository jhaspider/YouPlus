import Foundation
import SwiftData

enum AppAppearance: String, Codable, Sendable, CaseIterable {
    case system
    case light
    case dark
    /// Light until the check-in time, dark after.
    case auto
}

@Model
final class AppSettings {
    /// Minutes since midnight. Default 21:30.
    var checkInTime: Int
    var appearanceRaw: String

    init(
        checkInTime: Int = 21 * 60 + 30,
        appearance: AppAppearance = .system
    ) {
        self.checkInTime = checkInTime
        self.appearanceRaw = appearance.rawValue
    }

    @Transient
    var appearance: AppAppearance {
        get { AppAppearance(rawValue: appearanceRaw) ?? .system }
        set { appearanceRaw = newValue.rawValue }
    }
}
