import SwiftUI

/// Profile, ported from `app/(tabs)/profile.tsx`: an avatar and email at the top, then
/// Subscription and Settings sections of chevron rows, then Sign Out and Delete Account.
///
/// The privacy row opens the in-app explainer rather than a web page, because CLAUDE.md
/// §9.10 requires it and §6.1 wants the processor disclosure somewhere a reviewer can
/// reach without leaving the app.
struct ProfileView: View {
    @Environment(AppState.self) private var appState
    @Environment(ReadingStore.self) private var readingStore
    @Environment(StoreManager.self) private var store
    @Environment(\.openURL) private var openURL

    @State private var account: APIClient.Account?
    @State private var isWorking = false
    @State private var loadFailed = false
    @State private var confirmDelete = false
    @State private var showVoiceSettings = false
    @State private var selectedVoice = VoicePreference.selected
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                CelestialHeader(subtitle: "Your account")
                identity

                section("Subscription") {
                    row(icon: "creditcard.fill",
                        title: account?.subscribed == true ? "Manage Subscription" : "Upgrade",
                        subtitle: planLabel) {
                        if account?.subscribed == true {
                            openURL(URL(string: "https://apps.apple.com/account/subscriptions")!)
                        } else {
                            appState.showPaywall = true
                        }
                    }
                    row(icon: "arrow.clockwise", title: "Restore Purchases", subtitle: "Already subscribed?") {
                        Task { await restore() }
                    }
                }

                section("Settings") {
                    row(icon: "waveform", title: "Reading Voice", subtitle: "\(selectedVoice.name) · Destiny Pass") {
                        showVoiceSettings = true
                    }.accessibilityIdentifier("readingVoiceSettings")
                    row(icon: "lock.shield.fill", title: "Your Privacy", subtitle: "How we handle your photo") {
                        appState.navigate(.privacyExplainer)
                    }
                    row(icon: "doc.text.fill", title: "Privacy Policy", subtitle: "The full policy") {
                        openURL(URL(string: "https://destiny-lines-api.dry-base-037d.workers.dev/privacy")!)
                    }
                    row(icon: "doc.plaintext.fill", title: "Terms of Service", subtitle: "What you agreed to") {
                        openURL(URL(string: "https://destiny-lines-api.dry-base-037d.workers.dev/terms")!)
                    }
                    row(icon: "questionmark.circle.fill", title: "Beta Feedback", subtitle: "Send feedback through TestFlight") {
                        openURL(URL(string: "itms-beta://")!)
                    }
                }

                VStack(spacing: 12) {
                    OutlineButton(title: "Sign Out", isEnabled: !isWorking) {
                        Task {
                            await APIClient.shared.signOut()
                            readingStore.removeAll()
                            appState.signedOut()
                            await store.refreshEntitlement()
                        }
                    }

                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "trash.fill")
                            Text("Delete Account").font(Typography.button)
                        }
                        .foregroundStyle(Theme.error)
                        .padding(.vertical, 14)
                        .frame(maxWidth: .infinity)
                    }
                    .disabled(isWorking)
                }
                .padding(.top, 4)

                Text("For entertainment purposes only.")
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textSecondary)

                Spacer(minLength: 16) // clears the floating tab bar
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 20)
        }
        .appBackground()
        .task { await loadAccount() }
        .sheet(isPresented: $showVoiceSettings, onDismiss: { selectedVoice = VoicePreference.selected }) {
            VoiceSettingsView()
        }
        .refreshable { await loadAccount() }
        .alert("Delete your account?", isPresented: $confirmDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                confirmDelete = false
                Task { await deleteAccount() }
            }
        } message: {
            Text("This permanently removes your account and every reading. It cannot be undone. Deleting your account does not cancel an Apple subscription; manage it in your Apple account settings.")
        }
        .alert("Something went wrong", isPresented: Binding(
            get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var identity: some View {
        VStack(spacing: 10) {
            Image(systemName: "person.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(Theme.primary)
                .accessibilityHidden(true)
            Text(account?.email ?? "Your account")
                .font(Typography.subtitle)
                .foregroundStyle(Theme.text)
            Text(planLabel)
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var planLabel: String {
        guard let account else { return loadFailed ? "Account unavailable. Pull to refresh." : "Loading…" }
        if account.subscribed { return "Destiny Pass · 150 readings / month" }
        return "Free · \(account.freeReadingsRemaining) of \(account.freeReadingsLimit) readings left"
    }

    private func section<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(Typography.label)
                .foregroundStyle(Theme.textSecondary)
                .padding(.leading, 4)
            VStack(spacing: 10) { content() }
        }
    }

    private func row(
        icon: String,
        title: String,
        subtitle: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            GlassCard(padding: 16) {
                HStack(spacing: 14) {
                    Image(systemName: icon)
                        .font(.system(size: 20))
                        .foregroundStyle(Theme.primary)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(Typography.body)
                            .foregroundStyle(Theme.text)
                        Text(subtitle)
                            .font(Typography.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .combine)
    }

    private func loadAccount() async {
        do { account = try await APIClient.shared.account(); loadFailed = false }
        catch { loadFailed = true }
    }

    private func restore() async {
        isWorking = true
        defer { isWorking = false }
        await store.restore()
        errorMessage = store.restoreError
        account = try? await APIClient.shared.account()
    }

    private func deleteAccount() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await APIClient.shared.deleteAccount()
            readingStore.removeAll()
            appState.signedOut()
                            await store.refreshEntitlement()
        } catch {
            errorMessage = "Your account could not be deleted. Please try again."
        }
    }
}
