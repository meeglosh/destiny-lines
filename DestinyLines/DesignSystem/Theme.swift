import SwiftUI

/// Celestial Palmistry tokens from designs/stitch_ai_palm_reading_app.
enum Theme {
    static let background = Color(hex: 0x15111F)
    static let card = Color(hex: 0x211E2C)
    static let text = Color(hex: 0xFFF1D2)
    static let textSecondary = Color(hex: 0xCFC6B1)
    static let primary = Color(hex: 0xF6D365)
    static let secondary = Color(hex: 0x691A9F)
    static let accent = Color(hex: 0xC77DFF)
    static let highlight = Color(hex: 0xEACAff)
    static let error = Color(hex: 0xFFB4AB)
    static let success = Color(hex: 0x62DBAF)
    static let warning = Color(hex: 0xE5C07B)
    static let hairline = Color.white.opacity(0.09)
    static let cardGlow = primary.opacity(0.06)
    static let glass = card.opacity(0.92)
    static let screenGradient = LinearGradient(colors: [background, Color(hex: 0x20142F), background], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let subtleGradient = LinearGradient(colors: [card, Color(hex: 0x302339)], startPoint: .bottomLeading, endPoint: .topTrailing)
    static let goldGradient = LinearGradient(colors: [primary, Color(hex: 0xFFF1D2)], startPoint: .leading, endPoint: .trailing)
    static let cardRadius: CGFloat = 24
    static let buttonRadius: CGFloat = 16
    static let screenPadding: CGFloat = 20
    static let cardPadding: CGFloat = 20
}
extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, opacity: 1)
    }
}
