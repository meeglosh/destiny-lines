import StoreKit
import SwiftUI

/// Settings has no comp, so it's composed on the reusable ornate frame with a live title
/// and component row plates — which also lets the row list grow without redrawing art.
struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var readingStore
    @Environment(StoreManager.self) private var store
    @Environment(\.openURL) private var openURL

    @State private var isRestoring = false
    @State private var restoreMessage: String?
    @State private var confirmDelete = false
    @State private var deleteFailed = false

    var body: some View {
        JournalScreen {
            JournalHeader(eyebrow: "Make yourself at home", title: "Settings")
            VStack(spacing: 12) {
                    JournalRow(icon: "arrow.clockwise", title: "RESTORE PURCHASES",
                           subtitle: isRestoring ? "Restoring..." : "Recover a subscription") {
                        Task { await restore() }
                    }
                    JournalRow(icon: "crown.fill", title: "MANAGE SUBSCRIPTION",
                           subtitle: "Change or cancel your plan") {
                        openURL(URL(string: "https://apps.apple.com/account/subscriptions")!)
                    }
                    // §6.1 — the dedicated privacy row.
                    JournalRow(icon: "lock.shield.fill", title: "YOUR PRIVACY",
                           subtitle: "How we handle your photo") {
                        appState.navigate(.privacyExplainer)
                    }
                    JournalRow(icon: "doc.text.fill", title: "PRIVACY POLICY", subtitle: "The full policy") {
                        openURL(URL(string: "https://destinylines.app/privacy")!)
                    }
                    JournalRow(icon: "doc.plaintext.fill", title: "TERMS OF USE", subtitle: "The rules of the road") {
                        openURL(URL(string: "https://destinylines.app/terms")!)
                    }
                    JournalRow(icon: "envelope.fill", title: "CONTACT", subtitle: "Reach the keepers of the booth") {
                        openURL(URL(string: "mailto:support@destinylines.app")!)
                    }
                    JournalRow(icon: "trash.fill", title: "DELETE ACCOUNT", subtitle: "Remove your data for good") {
                        confirmDelete = true
                    }

            }
            Text("Destiny Lines is for entertainment purposes only. Readings are not medical, psychological, financial, or legal advice.")
                .font(Typography.caption).foregroundStyle(Theme.goldLight.opacity(0.6))
        }
        .alert("Restore Purchases", isPresented: Binding(get: { restoreMessage != nil }, set: { _ in restoreMessage = nil })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(restoreMessage ?? "")
        }
        .alert("Delete your account?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) { Task { await deleteAccount() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes your readings and profile permanently. Subscriptions are managed separately through the App Store.")
        }
        .alert("Something Went Wrong", isPresented: $deleteFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your account could not be deleted right now. Try again, or contact support.")
        }
    }

    private func restore() async {
        isRestoring = true
        defer { isRestoring = false }
        await store.restore()
        restoreMessage = store.isSubscribed
            ? "Your subscription has been restored."
            : "No active subscription was found for this Apple ID."
    }

    private func deleteAccount() async {
        do {
            try await SupabaseService.shared.deleteAccount()
            readingStore.removeAll()
            appState.tab = .home
            appState.phase = .launching
            appState.popToRoot()
        } catch {
            deleteFailed = true
        }
    }
}

/// The plain-language explainer behind Settings → Your Privacy (§6.1), where the OpenAI
/// processor disclosure lives.
struct PrivacyExplainerView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        JournalScreen {
            JournalBack()
            JournalHeader(eyebrow: "Your photo, your privacy", title: "A reading. Not a record.")
                    point("timer", "Your photo is deleted immediately",
                          "Your palm photo exists on our servers only for the seconds it takes to prepare your reading. As soon as your reading is ready — or if anything goes wrong — the photo is deleted. We never keep it, and it is never saved to your device by this app.")
                    point("eye.slash.fill", "No location, no identity",
                          "Before upload, the photo is re-encoded so it carries no location data, no device details, and no timestamps.")
                    point("arrow.up.forward.app.fill", "One trusted analyst",
                          "To create your reading, the photo is sent to OpenAI, the AI service that studies the lines. OpenAI may keep it briefly for safety monitoring — up to 30 days — and it is not used to train their models. Storage during upload is handled by Cloudflare.")
                    point("iphone", "Checked on your device first",
                          "Photos that don't show a hand are turned away on your device and never uploaded at all.")

        }
    }

    private func point(_ icon: String, _ title: String, _ body: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            IconMedallion(systemName: icon, diameter: 38)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(Typography.bodyStrong)
                    .foregroundStyle(Theme.gold)
                Text(body)
                    .font(Typography.caption)
                    .foregroundStyle(Theme.goldLight)
            }
        }
    }
}
