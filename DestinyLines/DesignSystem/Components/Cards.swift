import SwiftUI

/// `commonStyles.card` — solid card with a soft lime glow beneath it.
struct AppCard<Content: View>: View {
    var padding: CGFloat = Theme.cardPadding
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.cardRadius)
                    .fill(Theme.card)
            )
            // boxShadow: 0px 4px 12px rgba(178, 255, 89, 0.1)
            .shadow(color: Theme.cardGlow, radius: 6, x: 0, y: 4)
    }
}

/// `commonStyles.glassCard` — translucent fill with a lime hairline.
struct GlassCard<Content: View>: View {
    var padding: CGFloat = Theme.cardPadding
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.cardRadius)
                    .fill(Theme.glass)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardRadius)
                    .strokeBorder(Theme.hairline, lineWidth: 1)
            )
    }
}

/// The standard screen backdrop: flat indigo. Screens that carry the diagonal wash
/// (intro, auth, paywall) apply `Theme.screenGradient` themselves.
extension View {
    func appBackground(gradient: Bool = false) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if gradient {
                    Theme.screenGradient.ignoresSafeArea()
                } else {
                    Theme.background.ignoresSafeArea()
                }
            }
            .preferredColorScheme(.dark)
    }
}
