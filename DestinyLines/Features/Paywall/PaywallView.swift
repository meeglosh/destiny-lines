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
            }.padding(.leading, Theme.screenPadding).padding(.trailing, 12)
            ScrollView {
                VStack(spacing: 24) {
                    HStack(alignment: .center, spacing: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Every line, read in depth").font(Typography.title)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Longer readings of all four lines, with timelines and narration.")
                                .font(Typography.secondary).foregroundStyle(Theme.textSecondary)
                                .lineSpacing(Typography.secondaryLineSpacing)
                        }
                        HandArtwork().frame(width: 112, height: 168)
                    }
                    AppCard {
                        VStack(alignment: .leading, spacing: 16) {
                            benefit("In-depth palm readings", "Up to 150 readings per month.")
                            benefit("All four major lines", "Heart, head, life, and fate interpretations.")
                            benefit("Insights and timelines", "Reflect on themes and possibilities ahead.")
                            benefit("Narrated readings", "Five new AI narrations each month. Choose Marin or Cedar, with free saved replays.")
                        }
                    }
                    if store.isSubscribed {
                        Label("Your Destiny Pass is active", systemImage: "checkmark").font(Typography.label).foregroundStyle(Theme.text)
                        Link("Manage subscription", destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                            .font(Typography.label).foregroundStyle(Theme.primary)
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
                    if let message { Text(message).font(Typography.secondary).foregroundStyle(Theme.textSecondary).multilineTextAlignment(.center) }
                    if !store.isSubscribed && !store.products.isEmpty {
                        PrimaryButton(title: selected.map { "Subscribe · " + $0.displayPrice + term($0) } ?? "Choose a plan", isEnabled: selected != nil, isBusy: busy) {
                            Task { await purchase() }
                        }
                    }
                    if let selected {
                        Text("Renews automatically at \(selected.displayPrice)\(term(selected)) unless canceled at least 24 hours before renewal. Manage or cancel in your Apple account settings.")
                            .font(Typography.caption).foregroundStyle(Theme.textMuted).multilineTextAlignment(.center)
                    }
                    Button("Restore purchases") { Task { await restore() } }.disabled(busy).font(Typography.label).foregroundStyle(Theme.primary)
                        .frame(minHeight: 44)
                    VStack(spacing: 12) {
                        HStack(spacing: 24) {
                            Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                            Link("Privacy Policy", destination: URL(string: "https://destiny-lines-api.dry-base-037d.workers.dev/privacy")!)
                            Button("Purchase diagnostics") { showDiagnostics = true }
                                .accessibilityIdentifier("purchaseDiagnostics")
                        }.font(Typography.caption).foregroundStyle(Theme.textMuted)
                        Text("For entertainment and reflection only.").font(Typography.caption).foregroundStyle(Theme.textMuted)
                    }
                }.padding(Theme.screenPadding)
            }
        }.foregroundStyle(Theme.text).debugScrollAnchor().appBackground().interactiveDismissDisabled(busy).task { await load() }
        .onChange(of: store.products.map(\.id)) { _, _ in
            selected = store.products.first { $0.id == selected?.id } ?? store.yearly ?? store.monthly
        }
        .sheet(isPresented: $showDiagnostics) {
            PurchaseDiagnosticsView().environment(store)
        }
    }
    private func benefit(_ title: String, _ detail: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: "checkmark").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.textSecondary)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(Typography.label)
                Text(detail).font(Typography.secondary).foregroundStyle(Theme.textSecondary)
            }
        }
    }
    private func term(_ product: Product) -> String { product.id == StoreProducts.yearly ? " / year" : " / month" }
    private func plan(_ product: Product) -> some View {
        Button { selected = product } label: {
            AppCard(padding: 16) {
                HStack(spacing: 12) {
                    Image(systemName: selected?.id == product.id ? "largecircle.fill.circle" : "circle")
                        .font(.system(size: 20))
                        .foregroundStyle(selected?.id == product.id ? Theme.primary : Theme.textMuted)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(product.id == StoreProducts.yearly ? "Annual" : "Monthly").font(Typography.subtitle)
                        Text("Auto-renewing").font(Typography.caption).foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                    Text(product.displayPrice + term(product)).font(Typography.label).monospacedDigit()
                }
            }.overlay(RoundedRectangle(cornerRadius: Theme.cardRadius).strokeBorder(selected?.id == product.id ? Theme.primary : .clear, lineWidth: 1.5))
        }.buttonStyle(PressableButtonStyle()).disabled(busy).accessibilityAddTraits(selected?.id == product.id ? .isSelected : [])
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
