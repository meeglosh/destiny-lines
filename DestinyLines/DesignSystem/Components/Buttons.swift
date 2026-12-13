import SwiftUI

/// The one gold action on a screen: solid brass, dark label, soft top highlight.
struct PrimaryButton: View {
    let title: String
    var isEnabled = true
    var isBusy = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if isBusy {
                    ProgressView().tint(Theme.onPrimary)
                } else {
                    Text(title).font(Typography.button)
                }
            }
            .foregroundStyle(Theme.onPrimary)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(RoundedRectangle(cornerRadius: Theme.buttonRadius).fill(Theme.primary))
            .overlay(alignment: .top) {
                RoundedRectangle(cornerRadius: Theme.buttonRadius)
                    .strokeBorder(Color.white.opacity(0.25), lineWidth: 1)
                    .mask(LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .center))
            }
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!isEnabled || isBusy)
        .opacity(isEnabled ? 1 : 0.45)
        // While busy the label is replaced by a spinner, so without this VoiceOver has
        // nothing to announce.
        .accessibilityLabel(isBusy ? "Working" : title)
    }
}

/// A quiet alternative action: raised surface, hairline, primary text.
struct SecondaryButton: View {
    let title: String
    var icon: String? = nil
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SecondaryButtonLabel(title: title, icon: icon)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
    }
}

/// The secondary button's face, for controls like `PhotosPicker` and `ShareLink` that
/// supply their own action.
struct SecondaryButtonLabel: View {
    let title: String
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 8) {
            if let icon { Image(systemName: icon).font(.system(size: 16)).foregroundStyle(Theme.textSecondary) }
            Text(title).font(Typography.button)
        }
        .foregroundStyle(Theme.text)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, minHeight: 52)
        .background(RoundedRectangle(cornerRadius: Theme.buttonRadius).fill(Theme.raised))
        .overlay(RoundedRectangle(cornerRadius: Theme.buttonRadius).strokeBorder(Theme.hairlineStrong, lineWidth: 1))
    }
}

/// Kept for call sites that want a bordered secondary; it is the secondary button.
typealias OutlineButton = SecondaryButton

/// A plain text link in gold.
struct LinkButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typography.label)
                .foregroundStyle(Theme.primary)
                .padding(12)
        }
        .buttonStyle(.plain)
    }
}

/// Slight press-down, shared by every tappable surface.
struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(Theme.ease, value: configuration.isPressed)
    }
}
