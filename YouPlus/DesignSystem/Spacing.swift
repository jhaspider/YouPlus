import CoreGraphics

enum Spacing {
    static let screenSide: CGFloat = 28
    /// Content sits 8 pt below the top safe area (SPEC §4 "Spacing").
    /// Don't add the design's 50-pt top padding — the safe area already
    /// provides that; adding it again doubles the gap.
    static let screenTop: CGFloat = 8

    static let rowHeightMin: CGFloat = 52
    static let rowHeightMax: CGFloat = 56

    static let cardRadius: CGFloat = 18
    static let buttonHeight: CGFloat = 54
    static let buttonRadius: CGFloat = 27
    static let chipHeight: CGFloat = 40
    static let minTapTarget: CGFloat = 44
}
