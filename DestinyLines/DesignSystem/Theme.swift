import SwiftUI

/// Design tokens, ported exactly from the original app's `styles/commonStyles.ts`.
///
/// Deep indigo ground, lime primary, purple secondary, cyan highlight — the neon-mystic
/// palette, not the carnival gold it replaced.
enum Theme {

    // MARK: - Palette (commonStyles.ts `colors`)

    static let background = Color(hex: 0x120D2B)
    static let card = Color(hex: 0x1E1A36)
    static let text = Color.white
    static let textSecondary = Color(hex: 0xA0AEC0)
    static let primary = Color(hex: 0xB2FF59)
    static let secondary = Color(hex: 0x7928CA)
    static let accent = Color(hex: 0x4CAF50)
    static let highlight = Color(hex: 0x64FFDA)
    static let error = Color(hex: 0xFF3B30)
    static let success = Color(hex: 0x34C759)
    static let warning = Color(hex: 0xFF9500)

    /// Lime at 20% — the hairline on `glassCard` and on form inputs.
    static let hairline = primary.opacity(0.2)
    /// Lime at 10% — the card glow.
    static let cardGlow = primary.opacity(0.1)
    /// `glassCard`'s translucent fill: rgba(30, 26, 54, 0.8).
    static let glass = card.opacity(0.8)

    // MARK: - Gradients

    /// The screen wash used behind intro, auth and the paywall:
    /// background → secondary → background, on the leading-top to trailing-bottom
    /// diagonal, matching `LinearGradient` with start {0,0} end {1,1}.
    static let screenGradient = LinearGradient(
        colors: [background, secondary, background],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// A quieter version for screens that carry dense content over it.
    static let subtleGradient = LinearGradient(
        colors: [background, secondary.opacity(0.35), background],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: - Metrics

    /// `commonStyles.card` / `glassCard` corner radius.
    static let cardRadius: CGFloat = 16
    /// `buttonStyles` corner radius.
    static let buttonRadius: CGFloat = 12
    /// `commonStyles.content` horizontal padding.
    static let screenPadding: CGFloat = 20
    static let cardPadding: CGFloat = 20
}

extension Color {
    /// 0xRRGGBB literal, so the tokens above read like the source they came from.
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
