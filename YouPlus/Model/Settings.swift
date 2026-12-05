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
    var lastExportedAt: Date?
    /// Morning-heads-up switch. Optional so older records load; read
    /// `isMorningOn` (defaults to true per SPEC §2).
    var morningOnStored: Bool?
    /// Morning time in minutes since midnight. Optional for migration;
    /// read `morningTime` (defaults to 8:00 = 480 min).
    var morningTimeStored: Int?

    init(
        checkInTime: Int = 21 * 60 + 30,
        appearance: AppAppearance = .system,
        lastExportedAt: Date? = nil,
        morningOn: Bool = true,
        morningTime: Int = 8 * 60
    ) {
        self.checkInTime = checkInTime
        self.appearanceRaw = appearance.rawValue
        self.lastExportedAt = lastExportedAt
        self.morningOnStored = morningOn
        self.morningTimeStored = morningTime
    }

    @Transient
    var appearance: AppAppearance {
        get { AppAppearance(rawValue: appearanceRaw) ?? .system }
        set { appearanceRaw = newValue.rawValue }
    }

    @Transient
    var isMorningOn: Bool {
        get { morningOnStored ?? true }
        set { morningOnStored = newValue }
    }

    @Transient
    var morningTime: Int {
        get { morningTimeStored ?? (8 * 60) }
        set { morningTimeStored = newValue }
    }
}
