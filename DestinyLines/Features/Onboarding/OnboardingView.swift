import SwiftUI

struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @State private var agreed = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Wordmark()
                PageHeader(title: "Before your first reading",
                           detail: "Three things to know about what Destiny Lines is and how it handles your photo.")
                VStack(alignment: .leading, spacing: 12) {
                    info("For entertainment", "Destiny Lines creates imaginative palm readings using AI. They are entertainment, not medical, psychological, legal, or financial advice. Your palm does not predict your lifespan or your future.", "theatermasks")
                    info("Your photo", "With your permission, we send your palm photo to OpenAI to generate your reading. We delete it from our storage after processing. Your written reading is saved to your account.", "lock")
                    info("Your account", "Use your own palm photo. You must be at least 16 to use Destiny Lines. You can delete your account and saved readings from Profile.", "person")
                }
                Toggle(isOn: $agreed) {
                    Text("I am at least 16, agree to the Terms of Service and Privacy Policy, and consent to sending my palm photo to OpenAI for analysis.")
                        .font(Typography.secondary).lineSpacing(Typography.secondaryLineSpacing)
                        .foregroundStyle(Theme.textSecondary)
                }.tint(Theme.primary).accessibilityIdentifier("consentToggle")
                HStack(spacing: 24) {
                    Link("Terms of Service", destination: URL(string: "https://destiny-lines-api.dry-base-037d.workers.dev/terms")!)
                    Link("Privacy Policy", destination: URL(string: "https://destiny-lines-api.dry-base-037d.workers.dev/privacy")!)
                }.font(Typography.secondary).foregroundStyle(Theme.primary)
                PrimaryButton(title: "Continue", isEnabled: agreed) {
                    appState.hasAcceptedTerms = true
                    appState.phase = .auth
                }.accessibilityIdentifier("consentContinue")
            }.padding(Theme.screenPadding)
        }.foregroundStyle(Theme.text).debugScrollAnchor().appBackground()
    }
    private func info(_ title: String, _ detail: String, _ symbol: String) -> some View {
        AppCard {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol).font(.system(size: 17)).foregroundStyle(Theme.textSecondary)
                    .frame(width: 24, height: 22)
                VStack(alignment: .leading, spacing: 8) {
                    Text(title).font(Typography.subtitle)
                    Text(detail).font(Typography.secondary).foregroundStyle(Theme.textSecondary)
                        .lineSpacing(Typography.secondaryLineSpacing)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
