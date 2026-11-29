import SwiftUI

/// The six colours that make up the trail scene. Fixed per SPEC §5 so the
/// mountain always reads the same way regardless of accent colour; matches
/// the `L-today-light.dc.html` values in light mode.
struct TrailPalette {
    var sky: Color
    var backPeak: Color
    var frontPeak: Color
    var snow: Color
    var dashedTrail: Color
    var emptyRingStroke: Color

    /// Colour behind the empty waypoint rings — same as `sky` so they punch
    /// out of the mountain fills.
    var emptyRingFill: Color { sky }

    static let dark = TrailPalette(
        sky:             Color(red: 0x1A/255, green: 0x1B/255, blue: 0x45/255),
        backPeak:        Color(red: 0x3A/255, green: 0x3B/255, blue: 0x86/255),
        frontPeak:       Color(red: 0x26/255, green: 0x27/255, blue: 0x5E/255),
        snow:            Color(red: 0xF4/255, green: 0xF4/255, blue: 0xF8/255),
        dashedTrail:     Color(red: 0x8C/255, green: 0x8C/255, blue: 0xD0/255),
        emptyRingStroke: Color(red: 0x8C/255, green: 0x8C/255, blue: 0xD0/255)
    )

    static let light = TrailPalette(
        sky:             Color(red: 0xD7/255, green: 0xE6/255, blue: 0xF7/255),
        backPeak:        Color(red: 0xA3/255, green: 0xB4/255, blue: 0xE0/255),
        frontPeak:       Color(red: 0x7F/255, green: 0x92/255, blue: 0xC8/255),
        snow:            .white,
        dashedTrail:     Color(red: 0x5B/255, green: 0x67/255, blue: 0xA0/255),
        emptyRingStroke: Color(red: 0x5B/255, green: 0x67/255, blue: 0xA0/255)
    )

    static func `for`(scheme: ColorScheme) -> TrailPalette {
        scheme == .light ? .light : .dark
    }
}
