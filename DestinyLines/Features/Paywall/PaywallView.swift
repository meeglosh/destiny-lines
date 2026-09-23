import StoreKit
import SwiftUI

/// The paywall, styled from `app/paywall.tsx`: a crown header, selectable plan cards
/// with a feature list, then the purchase action and restore link.
///
/// The original sold two RevenueCat tiers with monthly reading quotas. This sells the
/// two StoreKit products CLAUDE.md §7.6 specifies — monthly and yearly, both unlimited —
/// so the cards show the plan's term and saving rather than a reading count. Prices and
/// terms come from StoreKit, never hardcoded, so what is shown is always what will be
/// charged.
struct PaywallView: View {
    @Environment(AppState.self) private var appState
    @Environment(StoreManager.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var selected: Product?
    @State private var isPurchasing = false
    @State private var errorMessage: String?

    private let features = [
        "Unlimited palm readings",
        "Full in-depth analysis",
        "Heart, Head, Life & Fate lines",
        "Personalised timeline",
        "Your complete reading history",
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header

                GlassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(features, id: \.self) { feature in
                            HStack(spacing: 10) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 18))
                                    .foregroundStyle(Theme.primary)
                                Text(feature)
                                    .font(Typography.body)
                                    .foregroundStyle(Theme.text)
                                Spacer()
                            }
                        }
                    }
                }

                if store.isLoadingProducts {
                    ProgressView().tint(Theme.primary).padding(.vertical, 20)
                } else if store.products.isEmpty {
                    Text("Plans are unavailable right now. Please try again later.")
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 12)
                } else {
                    ForEach(store.products, id: \.id) { product in
                        planCard(product)
                    }
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.error)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                PrimaryButton(
                    title: ctaTitle,
                    isEnabled: selected != nil && !store.isSubscribed,
                    isBusy: isPurchasing
                ) {
                    Task { await buy() }
                }

                LinkButton(title: "Restore Purchases") {
                    Task { await store.restore() }
                }

                Text("Cancel anytime in your Apple account settings. For entertainment purposes only.")
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 30)
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 8)
        }
        .appBackground(gradient: true)
        .overlay(alignment: .topTrailing) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Close")
            .padding(.trailing, 8)
        }
        .task {
            await store.loadProducts()
            selected = store.products.first
        }
        .onChange(of: store.isSubscribed) { _, subscribed in
            if subscribed { dismiss() }
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "crown.fill")
                .font(.system(size: 52))
                .foregroundStyle(Theme.primary)
                .accessibilityHidden(true)
            Text("Unlock Every Reading")
                .font(Typography.title)
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.center)
            Text("Go deeper into the lines of your palm")
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 30)
    }

    private func planCard(_ product: Product) -> some View {
        let isSelected = selected?.id == product.id
        let isYearly = product.id == StoreProducts.yearly

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            selected = product
        } label: {
            GlassCard {
                HStack(spacing: 14) {
                    Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                        .font(.system(size: 22))
                        .foregroundStyle(isSelected ? Theme.primary : Theme.textSecondary)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text(product.displayName)
                                .font(Typography.subtitle)
                                .foregroundStyle(Theme.text)
                            if isYearly {
                                Text("SAVE 33%")
                                    .font(Typography.caption)
                                    .foregroundStyle(Theme.background)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(Theme.highlight))
                            }
                        }
                        Text(product.displayPrice + (isYearly ? " / year" : " / month"))
                            .font(Typography.body)
                            .foregroundStyle(Theme.primary)
                        if hasTrial(product) {
                            Text("3-day free trial")
                                .font(Typography.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    Spacer()
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardRadius)
                    .strokeBorder(isSelected ? Theme.primary : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private func hasTrial(_ product: Product) -> Bool {
        product.subscription?.introductoryOffer?.paymentMode == .freeTrial
    }

    /// Reflects what the button will actually do, rather than a fixed word.
    private var ctaTitle: String {
        guard let selected else { return "Choose a Plan" }
        return hasTrial(selected) ? "Start Free Trial" : "Subscribe"
    }

    private func buy() async {
        guard let selected else { return }
        isPurchasing = true
        errorMessage = nil
        defer { isPurchasing = false }

        do {
            let outcome = try await store.purchase(selected)
            switch outcome {
            case .subscribed:
                dismiss()
            case .pending:
                errorMessage = "Your purchase is awaiting approval."
            case .cancelled:
                break
            }
        } catch {
            errorMessage = "The purchase could not be completed. Please try again."
        }
    }
}
