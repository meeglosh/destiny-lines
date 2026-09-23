import SwiftUI

/// §9.3a — no comp exists; designed in the established style. Shown when any gate
/// rejects the image. Never names a moderation category.
///
/// Copy runs what happened -> what to do -> what it cost you, in descending visual
/// weight. The fix is the only part the user can act on, so it carries the most weight;
/// the cause sets the voice above it, and the reassurance answers the question they
/// actually have, which is whether this burned their one free reading.
struct RejectionView: View {
    let reason: RejectionReason

    @Environment(AppState.self) private var appState

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                // Not "THE MIST CLEARS" — mist clearing promises a revelation, which is
                // the opposite of what happened here.
                BannerHeader(title: "NO READING YET")
                    .padding(.horizontal, 48)

                MarqueeFrame(cornerRadius: 90, bulbSpacing: 32, bulbSize: 4.5) {
                    ZStack {
                        Circle().fill(Theme.crimsonFill)
                        Image(systemName: "moon.stars.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(Theme.goldBevel)
                    }
                    .frame(width: 150, height: 150)
                }
                .accessibilityHidden(true)

                OrnateCard {
                    VStack(spacing: 10) {
                        Text(reason.message)
                            .font(Typography.bodyText)
                            .foregroundStyle(Theme.gold)
                            .multilineTextAlignment(.center)

                        Text(reason.guidance)
                            .font(Typography.bodyEmphasis)
                            .foregroundStyle(Theme.goldLight)
                            .multilineTextAlignment(.center)

                        OrnamentDivider()
                            .padding(.horizontal, 30)

                        Text("Your free reading is still waiting — this didn't use it.")
                            .font(Typography.caption)
                            .foregroundStyle(Theme.gold)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 24)

                VStack(spacing: Theme.cardSpacing) {
                    ListRow(icon: "photo.on.rectangle", title: "CHOOSE FROM PHOTOS", subtitle: "Upload from your library") {
                        appState.popToRoot()
                        appState.navigate(.capture)
                    }
                    ListRow(icon: "camera.fill", title: "TAKE PHOTO", subtitle: "Use your camera") {
                        appState.popToRoot()
                        appState.navigate(.capture)
                        appState.navigate(.align(source: .camera))
                    }
                }
                .padding(.horizontal, 24)
            }
            .padding(.vertical, 12)
        }
        .screenBackground()
        .navigationBarBackButtonHidden()
    }
}
