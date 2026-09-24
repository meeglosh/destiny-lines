import SwiftUI

/// `buttonStyles.primary` — lime fill, dark label, 12pt radius, 16/32 padding.
struct PrimaryButton: View {
    let title: String
    var isEnabled = true
    var isBusy = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if isBusy {
                    ProgressView().tint(Theme.background)
                } else {
                    Text(title).font(Typography.button)
                }
            }
            .foregroundStyle(Theme.background)
            .padding(.vertical, 16)
            .padding(.horizontal, 32)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: Theme.buttonRadius).fill(Theme.goldGradient))
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!isEnabled || isBusy)
        .opacity(isEnabled ? 1 : 0.5)
        // While busy the label is replaced by a spinner, so without this VoiceOver has
        // nothing to announce.
        .accessibilityLabel(isBusy ? "Working" : title)
    }
}

/// `buttonStyles.secondary` — purple fill.
struct SecondaryButton: View {
    let title: String
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typography.button)
                .foregroundStyle(Theme.text)
                .padding(.vertical, 16)
                .padding(.horizontal, 32)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: Theme.buttonRadius).fill(Theme.secondary))
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.5)
    }
}

/// `buttonStyles.outline` — transparent with a 2pt lime border and lime label.
struct OutlineButton: View {
    let title: String
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typography.button)
                .foregroundStyle(Theme.primary)
                .padding(.vertical, 14)
                .padding(.horizontal, 32)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: Theme.buttonRadius)
                        .strokeBorder(Theme.primary, lineWidth: 2)
                )
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.5)
    }
}

/// A plain text link in lime, as used for "Don't have an account? Sign Up".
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
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
