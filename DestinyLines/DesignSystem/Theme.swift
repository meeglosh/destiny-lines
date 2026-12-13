import SwiftUI

/// A palm reader's table at night: warm near-black cloth, lamplight text, one brass accent.
///
/// Surfaces come from a single warm neutral ramp with no hue of their own. Gold is the only
/// accent and is reserved for the primary action, the current selection and the traced palm
/// line.
///
/// WCAG contrast on background / card: text 15.1 / 14.4, textSecondary 7.3 / 6.9,
/// textMuted 5.3 / 5.0 (4.46 on raised, so keep muted text off raised surfaces),
/// primary 10.9 / 10.4, error 6.7 / 6.4; onPrimary on primary 10.9.
enum Theme {
    // Neutral ramp (warm)
    static let background = Color(hex: 0x161513)
    static let card = Color(hex: 0x1C1A18)
    static let raised = Color(hex: 0x262421)
    static let text = Color(hex: 0xEFE9DE)
    static let textSecondary = Color(hex: 0xAAA398)
    static let textMuted = Color(hex: 0x8F897F)
    static let hairline = Color(hex: 0xEFE9DE).opacity(0.08)
    static let hairlineStrong = Color(hex: 0xEFE9DE).opacity(0.14)

    // Accent: the brass of the hand
    static let primary = Color(hex: 0xE9C46A)
    static let onPrimary = Color(hex: 0x161513)

    // Semantic, toned to the ramp
    static let error = Color(hex: 0xF07A6E)
    static let success = Color(hex: 0x4CC38A)
    static let warning = Color(hex: 0xE0B25C)

    // Shape and rhythm (4pt grid)
    static let cardRadius: CGFloat = 16
    static let controlRadius: CGFloat = 10
    static let buttonRadius: CGFloat = 12
    static let screenPadding: CGFloat = 24
    static let cardPadding: CGFloat = 20

    /// One easing curve for every transition.
    static let ease = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.16)
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, opacity: 1)
    }
}
