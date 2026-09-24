import SwiftUI

/// Fonts and scale from Celestial Palmistry, with native Dynamic Type support.
enum Typography {
    static let title = Font.custom("PlayfairDisplayRoman-SemiBold", size: 32, relativeTo: .largeTitle)
    static let titleSmall = Font.custom("PlayfairDisplayRoman-SemiBold", size: 24, relativeTo: .title2)
    static let subtitle = Font.custom("PlayfairDisplayRoman-SemiBold", size: 20, relativeTo: .title3)
    static let body = Font.custom("PlusJakartaSans-Regular", size: 15, relativeTo: .body)
    static let secondary = Font.custom("PlusJakartaSans-Regular", size: 13, relativeTo: .subheadline)
    static let button = Font.custom("PlusJakartaSans-Regular_SemiBold", size: 15, relativeTo: .headline)
    static let label = Font.custom("PlusJakartaSans-Regular_SemiBold", size: 14, relativeTo: .subheadline)
    static let meterValue = Font.custom("PlayfairDisplayRoman-SemiBold", size: 28, relativeTo: .title)
    static let caption = Font.custom("PlusJakartaSans-Regular_Medium", size: 11, relativeTo: .caption)
    static let bodyLineSpacing: CGFloat = 5
    static let secondaryLineSpacing: CGFloat = 4
}
