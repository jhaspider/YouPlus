import SwiftUI

enum AppFont {
    static let displayName = "SpaceGrotesk-Bold"
    static let bodyName = "Inter-Regular"

    static func display(_ size: CGFloat) -> Font {
        .custom(displayName, size: size, relativeTo: .title)
    }

    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom(bodyName, size: size, relativeTo: .body).weight(weight)
    }
}

extension Font {
    /// Space Grotesk 28 bold — screen titles.
    static let screenTitle = AppFont.display(28)
    /// Space Grotesk 48 bold — big numbers on Progress and the Day badge.
    static let bigNumber = AppFont.display(48)
    /// Space Grotesk 40 bold — check-in card title.
    static let cardTitle = AppFont.display(40)
    /// Inter 13 semibold, uppercase, tracked — section labels.
    static let sectionLabel = AppFont.body(13, weight: .semibold)
    /// Inter 16 — default body.
    static let bodyText = AppFont.body(16)
    /// Inter 13–14 — small text.
    static let small = AppFont.body(13)
    /// Inter 12–13 — tags and chips.
    static let tag = AppFont.body(12)
}
