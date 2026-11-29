import SwiftUI

// Semantic colours (AppBackground, Surface, Did, …) are generated as
// Color.appBackground, Color.did, etc. from Assets.xcassets/Colors because
// ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS is on. Use
// those directly in views.

enum HabitColor: String, CaseIterable, Codable {
    case teal, indigo, blue, amber, rose, olive

    var color: Color {
        switch self {
        case .teal:   return Color(red: 0x2E / 255, green: 0x8C / 255, blue: 0x86 / 255)
        case .indigo: return Color(red: 0x65 / 255, green: 0x63 / 255, blue: 0xD9 / 255)
        case .blue:   return Color(red: 0x3A / 255, green: 0x86 / 255, blue: 0xD9 / 255)
        case .amber:  return Color(red: 0xD9 / 255, green: 0x85 / 255, blue: 0x3A / 255)
        case .rose:   return Color(red: 0xC7 / 255, green: 0x5A / 255, blue: 0x8E / 255)
        case .olive:  return Color(red: 0x8F / 255, green: 0xB3 / 255, blue: 0x4A / 255)
        }
    }

    /// Darkened card background for check-in cards (~55% brightness of the habit colour).
    var cardBackground: Color {
        switch self {
        case .teal:   return Color(red: 0x1A / 255, green: 0x4D / 255, blue: 0x49 / 255)
        case .indigo: return Color(red: 0x3C / 255, green: 0x3A / 255, blue: 0x94 / 255)
        case .blue:   return Color(red: 0x22 / 255, green: 0x50 / 255, blue: 0x7E / 255)
        case .amber:  return Color(red: 0x7E / 255, green: 0x4C / 255, blue: 0x1E / 255)
        case .rose:   return Color(red: 0x74 / 255, green: 0x32 / 255, blue: 0x53 / 255)
        case .olive:  return Color(red: 0x54 / 255, green: 0x6A / 255, blue: 0x2A / 255)
        }
    }
}
