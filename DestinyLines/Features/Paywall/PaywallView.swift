import StoreKit
import SwiftUI

/// Paywall over the painted background: the crystal trophy, feature wells, plan card
/// frames and the green CTA plate are painted; prices come live from StoreKit.
struct PaywallView: View {
    @Environment(StoreManager.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var selectedProductID = StoreProducts.yearly
    @State private var isPurchasing = false
    @State private var errorMessage: String?

    private var selectedProduct: Product? {
        store.products.first { $0.id == selectedProductID }
    }

    var body: some View {
        JournalScreen {
            HStack {
                Text("DESTINY LINES PLUS").font(Typography.caption).tracking(2).foregroundStyle(Theme.gold)
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark").frame(width: 44, height: 44) }.accessibilityLabel("Close")
            }
            JournalHeader(eyebrow: "Go a little deeper", title: "More room\nto explore.", subtitle: "Unlimited readings. New perspectives. A ritual of your own.")
            VStack(alignment: .leading, spacing: 20) {
                Label("Unlimited palm readings", systemImage: "infinity")
                Label("In-depth timelines and personal insights", systemImage: "sparkles")
                Label("A collection to revisit and share", systemImage: "book.closed")
            }.font(Typography.bodyText).padding(.vertical, 16)
            if store.products.isEmpty {
                ReadingCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(store.isLoadingProducts ? "Loading plans…" : "Plans are unavailable right now.").font(Typography.bodyStrong)
                        Text("Please try again in a moment. Your saved readings are always here.").font(Typography.bodyText)
                        Button("Retry") { Task { await store.loadProducts() } }.frame(minHeight: 44)
                    }
                }
            } else {
                ForEach(store.products, id: \.id) { product in
                    Button { selectedProductID = product.id } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(product.id == StoreProducts.yearly ? "Yearly" : "Monthly").font(Typography.heading)
                                Text(product.displayPrice + (product.id == StoreProducts.yearly ? " / year" : " / month")).font(Typography.bodyText)
                            }
                            Spacer()
                            Image(systemName: selectedProductID == product.id ? "checkmark.circle.fill" : "circle").foregroundStyle(Theme.gold)
                        }.padding(20).background(Theme.panel, in: RoundedRectangle(cornerRadius: 18))
                            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(selectedProductID == product.id ? Theme.gold : .clear, lineWidth: 1))
                    }.buttonStyle(.plain).accessibilityAddTraits(selectedProductID == product.id ? .isSelected : [])
                }
            }
            JournalButton(title: isPurchasing ? "Confirming…" : "Subscribe", icon: "arrow.right") { Task { await buy() } }
                .disabled(selectedProduct == nil || isPurchasing)
                .opacity(selectedProduct == nil ? 0.45 : 1)
            Text("Payment is charged to your Apple account. Subscriptions renew automatically unless canceled at least 24 hours before renewal. Manage or cancel in Settings.")
                .font(Typography.caption).foregroundStyle(Theme.goldLight.opacity(0.65))
            Button("Restore Purchases") { Task { await store.restore() } }.frame(minHeight: 44)
            HStack(spacing: 24) {
                Link("Privacy Policy", destination: URL(string: "https://destinylines.app/privacy")!)
                Link("Terms of Use", destination: URL(string: "https://destinylines.app/terms")!)
            }.font(Typography.caption)
        }
        .overlay { if isPurchasing { WorkingVeil(text: "Confirming your subscription…") } }
        .task {
            await store.loadProducts()
            if selectedProduct == nil, let first = store.products.first { selectedProductID = first.id }
            await store.refreshEntitlement()
        }
        .alert("A Cloud Passes", isPresented: Binding(get: { errorMessage != nil }, set: { _ in errorMessage = nil })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
        .onChange(of: store.isSubscribed) { _, subscribed in
            if subscribed { dismiss() }
        }
    }

    private func buy() async {
        guard let selectedProduct else {
            errorMessage = "Subscriptions are unavailable right now. Check your connection and try again."
            return
        }
        isPurchasing = true
        defer { isPurchasing = false }

        do {
            switch try await store.purchase(selectedProduct) {
            case .subscribed: dismiss()
            case .pending:    errorMessage = "Your purchase is awaiting approval."
            case .cancelled:  break
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
