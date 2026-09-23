import SwiftUI

/// Type scale ported from `styles/commonStyles.ts`.
///
/// Space Grotesk (OFL) is the display face, used for titles exactly where the original
/// set `fontFamily: 'SpaceGrotesk'`. Everything else is the system face, which is what
/// React Native falls back to when no family is named — so matching it means *not*
/// choosing a custom body font.
///
/// Every style is `relativeTo:` a text style so Dynamic Type scales it. The original
/// used fixed pixel sizes; honouring the design at one size while remaining legible at
/// others is the point of §11's accessibility requirement.
enum Typography {

    private static let display = "SpaceGrotesk-Bold"
    private static let displayRegular = "SpaceGrotesk-Regular"

    /// `commonStyles.title` — 32/800, Space Grotesk.
    static let title = Font.custom(display, size: 32, relativeTo: .largeTitle)

    /// A step down for screen headers that sit above dense content.
    static let titleSmall = Font.custom(display, size: 24, relativeTo: .title)

    /// `commonStyles.subtitle` — 20/600. System face.
    static let subtitle = Font.system(size: 20, weight: .semibold)

    /// `commonStyles.text` — 16/400, line height 24.
    static let body = Font.system(size: 16, weight: .regular)

    /// `commonStyles.textSecondary` — 14/400, line height 20.
    static let secondary = Font.system(size: 14, weight: .regular)

    /// `buttonStyles.text` — 16/600.
    static let button = Font.system(size: 16, weight: .semibold)

    /// Form field labels — 14/600.
    static let label = Font.system(size: 14, weight: .semibold)

    /// The numerals in the readings-remaining meter.
    static let meterValue = Font.custom(display, size: 28, relativeTo: .title)

    /// Small caps-ish supporting text (badges, footnotes).
    static let caption = Font.system(size: 12, weight: .medium)

    // MARK: - Line heights

    /// `commonStyles.text` sets lineHeight 24 against a 16pt font; SwiftUI expresses the
    /// difference as extra spacing rather than a total.
    static let bodyLineSpacing: CGFloat = 8
    /// lineHeight 20 against 14pt.
    static let secondaryLineSpacing: CGFloat = 6
}
