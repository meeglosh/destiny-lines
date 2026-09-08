import SwiftUI

/// Rejection state (§9.3a — no comp exists; composed on the ornate frame). Shown when any
/// gate turns the photo away: an in-character message keyed to the reason, the two capture
/// options again, and explicit reassurance that the free reading is untouched. Never names
/// a moderation category.
struct RejectionView: View {
    let reason: RejectionReason

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        JournalScreen {
            JournalBack()
            JournalHeader(eyebrow: "Let’s try another photo", title: "A clearer view.", subtitle: reason.message)
            PalmSeal().frame(maxWidth: .infinity)
            Text("Your free reading has not been used.").font(Typography.bodyEmphasis)
            JournalButton(title: "Take Photo", icon: "camera") {
                appState.popToRoot()
                appState.navigate(.capture)
                appState.navigate(.align(source: .camera))
            }
            JournalButton(title: "Choose from Photos", icon: "photo", secondary: true) {
                appState.popToRoot()
                appState.navigate(.capture)
            }
        }
        .navigationBarBackButtonHidden()
    }
}
