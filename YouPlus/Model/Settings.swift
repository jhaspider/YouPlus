import Foundation
import SwiftData

enum AppAppearance: String, Codable, Sendable, CaseIterable {
    case system
    case light
    case dark
    /// Light until the check-in time, dark after.
    case auto
}

/// SPEC §8 "Roast mode": four levels. Default is `.spicy`. `.off` uses the
/// built-in plain copy everywhere.
enum RoastLevel: String, Codable, Sendable, CaseIterable, Identifiable {
    case off
    case mild
    case spicy
    case savage

    var id: String { rawValue }

    var label: String {
        switch self {
        case .off:    return "Off"
        case .mild:   return "Mild"
        case .spicy:  return "Spicy"
        case .savage: return "Savage"
        }
    }

    /// Short label shown on the Day done roast card ("MILD ROAST" etc).
    var cardTag: String {
        switch self {
        case .off:    return ""
        case .mild:   return "Mild roast"
        case .spicy:  return "Spicy roast"
        case .savage: return "Savage roast"
        }
    }

    /// The next level up for "Roast me harder" (Savage sticks at Savage).
    var hardener: RoastLevel {
        switch self {
        case .off:    return .mild
        case .mild:   return .spicy
        case .spicy:  return .savage
        case .savage: return .savage
        }
    }

    var isOn: Bool { self != .off }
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
    /// Roast level raw. Optional so older records migrate; read `roastLevel`
    /// (defaults to `.spicy`, SPEC §2).
    var roastLevelRaw: String?
    /// GIFs toggle. Optional for migration; read `isRoastGIFsOn`
    /// (defaults to true, SPEC §2).
    var roastGIFsStored: Bool?

    init(
        checkInTime: Int = 21 * 60 + 30,
        appearance: AppAppearance = .system,
        lastExportedAt: Date? = nil,
        morningOn: Bool = true,
        morningTime: Int = 8 * 60,
        roastLevel: RoastLevel = .spicy,
        roastGIFs: Bool = true
    ) {
        self.checkInTime = checkInTime
        self.appearanceRaw = appearance.rawValue
        self.lastExportedAt = lastExportedAt
        self.morningOnStored = morningOn
        self.morningTimeStored = morningTime
        self.roastLevelRaw = roastLevel.rawValue
        self.roastGIFsStored = roastGIFs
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

    @Transient
    var roastLevel: RoastLevel {
        get { roastLevelRaw.flatMap(RoastLevel.init(rawValue:)) ?? .spicy }
        set { roastLevelRaw = newValue.rawValue }
    }

    @Transient
    var isRoastGIFsOn: Bool {
        get { roastGIFsStored ?? true }
        set { roastGIFsStored = newValue }
    }
}
