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
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 16) {
                    PageHeader(title: "Profile")
                    identity
                }

                section("Subscription") {
                    row(icon: "creditcard",
                        title: account?.subscribed == true ? "Manage subscription" : "Upgrade to Destiny Pass",
                        subtitle: planLabel) {
                        if account?.subscribed == true {
                            openURL(URL(string: "https://apps.apple.com/account/subscriptions")!)
                        } else {
                            appState.showPaywall = true
                        }
                    }
                    RowDivider()
                    row(icon: "arrow.clockwise", title: "Restore purchases", subtitle: "Already subscribed?") {
                        Task { await restore() }
                    }
                }

                section("Settings") {
                    row(icon: "waveform", title: "Reading voice", subtitle: "\(selectedVoice.name) · Destiny Pass") {
                        showVoiceSettings = true
                    }.accessibilityIdentifier("readingVoiceSettings")
                    RowDivider()
                    row(icon: "lock", title: "Your privacy", subtitle: "How we handle your photo") {
                        appState.navigate(.privacyExplainer)
                    }
                    RowDivider()
                    row(icon: "doc.text", title: "Privacy policy", subtitle: "The full policy") {
                        openURL(URL(string: "https://destiny-lines-api.dry-base-037d.workers.dev/privacy")!)
                    }
                    RowDivider()
                    row(icon: "doc.plaintext", title: "Terms of service", subtitle: "What you agreed to") {
                        openURL(URL(string: "https://destiny-lines-api.dry-base-037d.workers.dev/terms")!)
                    }
                    RowDivider()
                    row(icon: "bubble.left", title: "Beta feedback", subtitle: "Send feedback through TestFlight") {
                        openURL(URL(string: "itms-beta://")!)
                    }
                }

                VStack(spacing: 12) {
                    SecondaryButton(title: "Sign out", isEnabled: !isWorking) {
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
                        Text("Delete account").font(Typography.button)
                            .foregroundStyle(Theme.error)
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .disabled(isWorking)

                    Text("For entertainment purposes only.")
                        .font(Typography.caption)
                        .foregroundStyle(Theme.textMuted)
                }

                Spacer(minLength: 16) // clears the floating tab bar
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 24)
        }
        .debugScrollAnchor().appBackground()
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
        VStack(alignment: .leading, spacing: 4) {
            Text(account?.email ?? "Your account")
                .font(Typography.subtitle)
                .foregroundStyle(Theme.text)
            Text(planLabel)
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(Typography.label)
                .foregroundStyle(Theme.textSecondary)
                .padding(.leading, 4)
                .accessibilityAddTraits(.isHeader)
            RowGroup { content() }
        }
    }

    private func row(
        icon: String,
        title: String,
        subtitle: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ListRow(icon: icon, title: title, detail: subtitle)
        }
        .buttonStyle(RowButtonStyle())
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
