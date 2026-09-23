import SwiftUI

/// Profile, ported from `app/(tabs)/profile.tsx`: an avatar and email at the top, then
/// Subscription and Settings sections of chevron rows, then Sign Out and Delete Account.
///
/// The privacy row opens the in-app explainer rather than a web page, because CLAUDE.md
/// §9.10 requires it and §6.1 wants the processor disclosure somewhere a reviewer can
/// reach without leaving the app.
struct ProfileView: View {
    @Environment(AppState.self) private var appState
    @Environment(StoreManager.self) private var store
    @Environment(\.openURL) private var openURL

    @State private var account: APIClient.Account?
    @State private var isWorking = false
    @State private var confirmDelete = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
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
                    row(icon: "lock.shield.fill", title: "Your Privacy", subtitle: "How we handle your photo") {
                        appState.navigate(.privacyExplainer)
                    }
                    row(icon: "doc.text.fill", title: "Privacy Policy", subtitle: "The full policy") {
                        openURL(URL(string: "https://destinylines.app/privacy")!)
                    }
                    row(icon: "doc.plaintext.fill", title: "Terms of Service", subtitle: "What you agreed to") {
                        openURL(URL(string: "https://destinylines.app/terms")!)
                    }
                    row(icon: "questionmark.circle.fill", title: "Support", subtitle: "support@destinylines.app") {
                        openURL(URL(string: "mailto:support@destinylines.app")!)
                    }
                }

                VStack(spacing: 12) {
                    OutlineButton(title: "Sign Out", isEnabled: !isWorking) {
                        APIClient.shared.signOut()
                        appState.signedOut()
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

                Spacer(minLength: 100) // clears the floating tab bar
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 20)
        }
        .appBackground()
        .task { account = try? await APIClient.shared.account() }
        .alert("Delete your account?", isPresented: $confirmDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { Task { await deleteAccount() } }
        } message: {
            Text("This permanently removes your account and every reading. It cannot be undone.")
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
        guard let account else { return "Loading…" }
        if account.subscribed { return "Premium · unlimited readings" }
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

    private func restore() async {
        isWorking = true
        defer { isWorking = false }
        await store.restore()
        account = try? await APIClient.shared.account()
    }

    private func deleteAccount() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await APIClient.shared.deleteAccount()
            appState.signedOut()
        } catch {
            errorMessage = "Your account could not be deleted. Please try again."
        }
    }
}
