import StoreKit
import SwiftUI

struct PaywallView: View {
    @Environment(StoreManager.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var selected: Product?
    @State private var busy = false
    @State private var message: String?
    @State private var showDiagnostics = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Destiny Pass").font(Typography.subtitle)
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark").frame(width: 44, height: 44) }.accessibilityLabel("Close").disabled(busy)
            }.padding(.horizontal, 20)
            ScrollView {
                VStack(spacing: 24) {
                    CelestialHero()
                    CelestialBadge(title: "DESTINY PASS")
                    Text("Go deeper into\nyour own story.").font(Typography.title).multilineTextAlignment(.center)
                    Text("More perspectives. Richer readings. A journal of discovery, always close at hand.")
                        .font(Typography.body).foregroundStyle(Theme.textSecondary).multilineTextAlignment(.center).lineSpacing(4)
                    GlassCard {
                        VStack(alignment: .leading, spacing: 20) {
                            benefit("In-depth AI palm readings", "Explore with up to 150 readings per month.")
                            benefit("All four major palm lines", "Heart, head, life, and fate interpretations.")
                            benefit("Personal insights & timelines", "Reflect on themes and possibilities ahead.")
                            benefit("Natural AI narration", "Five new narrations each month. Choose Marin or Cedar, with free saved replays.")
                        }
                    }
                    if store.isSubscribed {
                        Label("Your Destiny Pass is active", systemImage: "checkmark.seal.fill").foregroundStyle(Theme.primary)
                        Link("Manage Subscription", destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                    } else if store.isLoadingProducts {
                        ProgressView("Loading plans…").tint(Theme.primary)
                    } else if store.products.isEmpty {
                        VStack(spacing: 12) {
                            Text("Plans are unavailable").font(Typography.body)
                            Text(store.productLoadMessage ?? "The App Store has not supplied subscription plans.")
                                .font(Typography.secondary).foregroundStyle(Theme.textSecondary).multilineTextAlignment(.center)
                            Button("Try again") { Task { await load() } }.foregroundStyle(Theme.primary)
                        }
                    } else {
                        ForEach(store.products, id: \.id) { product in plan(product) }
                    }
                    if let message { Text(message).font(Typography.secondary).foregroundStyle(Theme.highlight).multilineTextAlignment(.center) }
                    if !store.isSubscribed && !store.products.isEmpty {
                        PrimaryButton(title: selected.map { "Subscribe · " + $0.displayPrice + term($0) } ?? "Choose a Plan", isEnabled: selected != nil, isBusy: busy) {
                            Task { await purchase() }
                        }
                    }
                    if let selected {
                        Text("Renews automatically at \(selected.displayPrice)\(term(selected)) unless canceled at least 24 hours before renewal. Manage or cancel in your Apple account settings.")
                            .font(Typography.caption).foregroundStyle(Theme.textSecondary).multilineTextAlignment(.center)
                    }
                    Button("Restore Purchases") { Task { await restore() } }.disabled(busy).font(Typography.label).foregroundStyle(Theme.primary)
                    Button("Purchase diagnostics") { showDiagnostics = true }
                        .font(Typography.caption).foregroundStyle(Theme.textSecondary)
                        .accessibilityIdentifier("purchaseDiagnostics")
                    HStack {
                        Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                        Spacer()
                        Link("Privacy Policy", destination: URL(string: "https://destiny-lines-api.dry-base-037d.workers.dev/privacy")!)
                    }.font(Typography.caption).foregroundStyle(Theme.textSecondary)
                    Text("For entertainment and reflection only.").font(Typography.caption).foregroundStyle(Theme.textSecondary)
                }.padding(20)
            }
        }.foregroundStyle(Theme.text).appBackground().interactiveDismissDisabled(busy).task { await load() }
        .onChange(of: store.products.map(\.id)) { _, _ in
            selected = store.products.first { $0.id == selected?.id } ?? store.yearly ?? store.monthly
        }
        .sheet(isPresented: $showDiagnostics) {
            PurchaseDiagnosticsView().environment(store)
        }
    }
    private func benefit(_ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.primary).font(.title3)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(Typography.label)
                Text(detail).font(Typography.secondary).foregroundStyle(Theme.textSecondary)
            }
        }
    }
    private func term(_ product: Product) -> String { product.id == StoreProducts.yearly ? " / year" : " / month" }
    private func plan(_ product: Product) -> some View {
        Button { selected = product } label: {
            GlassCard {
                HStack(spacing: 12) {
                    Image(systemName: selected?.id == product.id ? "checkmark.circle.fill" : "circle").foregroundStyle(Theme.primary)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(product.id == StoreProducts.yearly ? "Annual Pass" : "Monthly Pass").font(Typography.subtitle)
                        Text("Full access · Auto-renewing").font(Typography.caption).foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                    Text(product.displayPrice + term(product)).font(Typography.label)
                }
            }.overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(selected?.id == product.id ? Theme.primary : .clear))
        }.buttonStyle(.plain).disabled(busy).accessibilityAddTraits(selected?.id == product.id ? .isSelected : [])
    }
    private func load() async { await store.loadProducts(); selected = store.yearly ?? store.monthly }
    private func purchase() async {
        guard let selected else { return }
        busy = true; message = nil
        defer { busy = false }
        do {
            switch try await store.purchase(selected) {
            case .subscribed: message = "Your Destiny Pass is ready."; dismiss()
            case .pending: message = "Your purchase is awaiting approval. Access will update automatically."
            case .cancelled: break
            }
        } catch { message = "We couldn't complete the purchase. Please try again." }
    }
    private func restore() async {
        busy = true; defer { busy = false }
        await store.restore()
        message = store.restoreError ?? (store.isSubscribed ? "Your Destiny Pass has been restored." : "No active subscription was found for this Apple account and Destiny Lines account.")
    }
}
