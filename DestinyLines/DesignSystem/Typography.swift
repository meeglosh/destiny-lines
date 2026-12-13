import SwiftUI

/// Playfair Display for large headlines only, Plus Jakarta Sans for everything else.
/// Weights stay at 400 and 500; hierarchy comes from size and color.
enum Typography {
    static let title = Font.custom("PlayfairDisplayRoman-Regular", size: 32, relativeTo: .largeTitle)
    static let titleSmall = Font.custom("PlayfairDisplayRoman-Regular", size: 24, relativeTo: .title2)
    static let subtitle = Font.custom("PlusJakartaSans-Regular_Medium", size: 17, relativeTo: .headline)
    static let body = Font.custom("PlusJakartaSans-Regular", size: 16, relativeTo: .body)
    static let secondary = Font.custom("PlusJakartaSans-Regular", size: 14, relativeTo: .subheadline)
    static let button = Font.custom("PlusJakartaSans-Regular_Medium", size: 16, relativeTo: .headline)
    static let label = Font.custom("PlusJakartaSans-Regular_Medium", size: 15, relativeTo: .subheadline)
    static let meterValue = Font.custom("PlayfairDisplayRoman-Regular", size: 28, relativeTo: .title)
    static let caption = Font.custom("PlusJakartaSans-Regular", size: 13, relativeTo: .caption)
    static let bodyLineSpacing: CGFloat = 6
    static let secondaryLineSpacing: CGFloat = 4
}
