import SwiftUI

struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @State private var agreed = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                CelestialHeader(subtitle: "Before your first reading")
                Text("A little clarity\nbefore the mystery.").font(Typography.title)
                info("Made for reflection", "Destiny Lines creates imaginative palm readings using AI. They are entertainment, not medical, psychological, legal, or financial advice. Your palm does not predict your lifespan or your future.", "sparkles")
                info("Your photo, handled with care", "With your permission, we send your palm photo to OpenAI to generate your reading. We delete it from our storage after processing. Your written reading is saved to your account.", "lock.shield")
                info("Your choices matter", "Use your own palm photo. You must be at least 16 to use Destiny Lines. You can delete your account and saved readings from Profile.", "person.crop.circle")
                Toggle(isOn: $agreed) {
                    Text("I am at least 16, agree to the Terms of Service and Privacy Policy, and consent to sending my palm photo to OpenAI for analysis.")
                        .font(Typography.secondary)
                }.tint(Theme.primary).accessibilityIdentifier("consentToggle")
                HStack {
                    Link("Terms of Service", destination: URL(string: "https://destiny-lines-api.dry-base-037d.workers.dev/terms")!)
                    Spacer()
                    Link("Privacy Policy", destination: URL(string: "https://destiny-lines-api.dry-base-037d.workers.dev/privacy")!)
                }.font(Typography.caption).foregroundStyle(Theme.highlight)
                PrimaryButton(title: "Continue", isEnabled: agreed) {
                    appState.hasAcceptedTerms = true
                    appState.phase = .auth
                }.accessibilityIdentifier("consentContinue")
            }.padding(24)
        }.foregroundStyle(Theme.text).appBackground()
    }
    private func info(_ title: String, _ detail: String, _ symbol: String) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label(title, systemImage: symbol).font(Typography.subtitle).foregroundStyle(Theme.primary)
                Text(detail).font(Typography.secondary).foregroundStyle(Theme.textSecondary).lineSpacing(4)
            }
        }
    }
}
