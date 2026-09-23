import SwiftUI

/// Rejection state (§9.3a — no comp exists; composed on the ornate frame). Shown when any
/// gate turns the photo away. Never names a moderation category.
///
/// Copy structure is what happened -> what to do -> what it cost you, in that order and in
/// descending visual weight. The fix is the only part the user can act on, so it is the
/// most prominent thing on the screen; the flavour line sets the voice above it, and the
/// reassurance closes the loop on the question they actually have, which is whether this
/// just burned their one free reading.
struct RejectionView: View {
    let reason: RejectionReason

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ArtScreen(image: "bg_frame", fit: true) { art in
            BackButton { dismiss() }
                .artFrame(ArtChrome.backFrame())

            VStack(spacing: art.frame.height * 0.014) {
                // Not "THE MIST CLEARS" — mist clearing promises a revelation, which is
                // the opposite of what happened here.
                Text("NO READING YET")
                    .font(.custom("Baskerville-Bold", size: art.fontSize(0.026)))
                    .foregroundStyle(Theme.goldBevel)
                    .shadow(color: Theme.glow.opacity(0.35), radius: 8)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)

                OrnamentDivider()
                    .frame(width: art.frame.width * 0.55)

                IconMedallion(systemName: "moon.stars.fill", diameter: art.frame.width * 0.22)
                    .padding(.vertical, art.frame.height * 0.012)

                Text(reason.message)
                    .font(.custom("AlegreyaSans-Regular", size: art.fontSize(0.0142)))
                    .foregroundStyle(Theme.gold)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text(reason.guidance)
                    .font(.custom("AlegreyaSans-Medium", size: art.fontSize(0.0165)))
                    .foregroundStyle(Theme.goldLight)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, art.frame.height * 0.006)

                Text("Your free reading is still waiting — this didn't use it.")
                    .font(.custom("AlegreyaSans-Regular", size: art.fontSize(0.0128)))
                    .foregroundStyle(Theme.gold)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, art.frame.height * 0.008)
            }
            .artFrame(art.rect(0.13, 0.19, 0.74, 0.44))

            VStack(spacing: art.frame.height * 0.010) {
                ArtRow(icon: "photo.on.rectangle", title: "CHOOSE FROM PHOTOS",
                       subtitle: "Upload from your library") {
                    appState.popToRoot()
                    appState.navigate(.photoLibrary)
                }
                ArtRow(icon: "camera.fill", title: "TAKE PHOTO", subtitle: "Use your camera") {
                    appState.popToRoot()
                    appState.navigate(.capture)
                    appState.navigate(.align(source: .camera))
                }
            }
            .artFrame(art.rect(0.115, 0.645, 0.77, 0.19))
        }
        .navigationBarBackButtonHidden()
    }
}
