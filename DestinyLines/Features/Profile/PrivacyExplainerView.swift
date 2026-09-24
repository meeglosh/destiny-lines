import SwiftUI

/// The plain-language explainer behind Profile → Your Privacy (CLAUDE.md §6.1, §9.10).
///
/// Every claim here is scoped to what *we* do and names the processor, because the photo
/// really does transit OpenAI and ZDR is not available on this account (§6.1 item 7). The
/// banned phrasings — "never leaves your device", "no one ever sees it", "100% private" —
/// are deliberately absent.
struct PrivacyExplainerView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(Theme.primary)
                        .accessibilityHidden(true)
                    Text("Your Privacy")
                        .font(Typography.title)
                        .foregroundStyle(Theme.text)
                    Text("How we handle your photo")
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, 4)

                point(icon: "timer",
                      title: "Your photo is removed after processing",
                      body: "We delete your temporary palm photo after analysis completes, including handled errors. If an upload or request is interrupted, a temporary copy can remain until storage cleanup. The app does not save your palm photo to its own storage.")

                point(icon: "eye.slash.fill",
                      title: "No location, no identity",
                      body: "Before upload, the photo is re-encoded so it carries no location data, no device details, and no timestamps.")

                point(icon: "arrow.up.forward.app.fill",
                      title: "One trusted analyst",
                      body: "To create your reading, the photo is sent to OpenAI, the AI service that studies the lines. OpenAI may keep it briefly for safety monitoring (up to 30 days), and it is not used to train their models. Storage during upload is handled by Cloudflare.")

                point(icon: "waveform",
                      title: "Natural voice narration",
                      body: "When you request narration, OpenAI turns your written reading into AI-generated audio. We save the audio privately with Cloudflare so you can replay it without another narration credit. Your voice preference is saved on this device. Deleting your account also removes saved narrations.")

                point(icon: "iphone",
                      title: "Checked on your phone first",
                      body: "Before anything is uploaded, your phone checks that the photo contains a hand. If it doesn't, the photo never leaves your device at all.")

                Text("The full privacy policy names every processor and retention window.")
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)

                Spacer(minLength: 40)
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 20)
        }
        .appBackground()
        .navigationBarBackButtonHidden()
        .overlay(alignment: .topLeading) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Close")
            .padding(.leading, 8)
        }
    }

    private func point(icon: String, title: String, body: String) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Image(systemName: icon)
                        .font(.system(size: 20))
                        .foregroundStyle(Theme.primary)
                    Text(title)
                        .font(Typography.subtitle)
                        .foregroundStyle(Theme.text)
                }
                Text(body)
                    .font(Typography.body)
                    .lineSpacing(Typography.bodyLineSpacing)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
