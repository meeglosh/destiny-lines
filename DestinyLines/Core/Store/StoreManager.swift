import Foundation
import StoreKit
import OSLog

/// Result of attempting a purchase, in terms the paywall cares about.
enum PurchaseOutcome: Equatable {
    case subscribed
    case pending
    case cancelled
}

enum StoreError: LocalizedError {
    case failedVerification
    case productUnavailable

    var errorDescription: String? {
        switch self {
        case .failedVerification:
            return "That purchase could not be verified. Please try again."
        case .productUnavailable:
            return "That subscription is not available right now."
        }
    }
}

/// StoreKit 2 wrapper. Owns product loading, purchasing, and the local view of entitlement.
///
/// Entitlement shown here is a convenience for the UI. `analyze-palm` enforces entitlement
/// server-side (CLAUDE.md §6.5), and this type mirrors transactions up to the API so the
/// server has something to enforce against.
@Observable
@MainActor
final class StoreManager {
    private(set) var products: [Product] = []
    private(set) var isSubscribed = false
    private(set) var isLoadingProducts = false
    private(set) var restoreError: String?
    private(set) var productLoadMessage: String?
    private(set) var productLoadResult = "Not requested"
    private(set) var productLoadDate: Date?
    private(set) var storefrontCountry = "Unavailable"
    private(set) var productErrorCodes = "None"
    @ObservationIgnored private let productLoader: () async throws -> [Product]

    var purchaseDiagnosticReport: String {
        let bundle = Bundle.main
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return """
        Destiny Lines purchase diagnostics
        App: \(version) (\(build))
        Bundle: \(bundle.bundleIdentifier ?? "unknown")
        OS: \(ProcessInfo.processInfo.operatingSystemVersionString)
        Storefront: \(storefrontCountry)
        Payments allowed: \(AppStore.canMakePayments ? "yes" : "no")
        Requested at: \(productLoadDate?.ISO8601Format() ?? "not yet")
        Result: \(productLoadResult)
        Requested IDs: \(StoreProducts.all.joined(separator: ", "))
        Returned IDs: \(products.map(\.id).joined(separator: ", "))
        Error codes: \(productErrorCodes)
        """
    }

    /// Keep support reports free of arbitrary userInfo, receipts, URLs and account data.
    static func errorCodes(_ error: Error) -> String {
        var current: NSError? = error as NSError
        var codes: [String] = []
        var visited = Set<ObjectIdentifier>()
        while let item = current, codes.count < 5, visited.insert(ObjectIdentifier(item)).inserted {
            codes.append("\(item.domain) (\(item.code))")
            current = item.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        return codes.joined(separator: " -> ")
    }

    /// Called with the signed transaction JWS whenever entitlement changes, so it can be
    /// POSTed to the `verify-subscription` Edge Function. Set by the app layer once the
    /// API client exists; unset until then, which leaves the local entitlement intact.
    var mirrorEntitlement: ((String) async throws -> Void)?

    private let logger = Logger(subsystem: "com.destiny-lines.app", category: "StoreKit")

    private var updatesTask: Task<Void, Never>?

    var monthly: Product? { products.first { $0.id == StoreProducts.monthly } }
    var yearly: Product? { products.first { $0.id == StoreProducts.yearly } }

    init(productLoader: @escaping () async throws -> [Product] = {
        try await Product.products(for: StoreProducts.all)
    }) {
        self.productLoader = productLoader
        // Must run for the app's lifetime to catch renewals, refunds, Ask-to-Buy approvals,
        // and purchases made on another device (CLAUDE.md §7.8).
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                guard let self else { return }
                await self.handle(update)
            }
        }
    }

    // No deinit cancelling `updatesTask`: this type is app-scoped and the listener is meant
    // to run for the app's lifetime, so there is no teardown path to handle.

    // MARK: - Products

    func loadProducts() async {
        guard !isLoadingProducts else { return }
        isLoadingProducts = true
        productLoadDate = .now
        productLoadResult = "Request in progress"
        productLoadMessage = nil
        productErrorCodes = "None"
        storefrontCountry = "Checking"
        Task { [weak self] in
            let storefront = await Storefront.current
            self?.storefrontCountry = storefront?.countryCode ?? "Unavailable"
        }
        defer { isLoadingProducts = false }

        do {
            let loaded = try await productLoader()
            // Preserve the order declared in StoreProducts rather than StoreKit's ordering.
            products = StoreProducts.all.compactMap { id in
                loaded.first { $0.id == id }
            }
            let missing = StoreProducts.all.filter { id in !loaded.contains { $0.id == id } }
            productLoadResult = "Apple returned \(products.count) of \(StoreProducts.all.count) plans"
            if products.isEmpty {
                productLoadMessage = "The App Store returned no subscription plans. No purchase was attempted."
            }
            if !missing.isEmpty {
                logger.error("App Store returned no product for: \(missing.joined(separator: ","), privacy: .public)")
            }
        } catch {
            let failure = error as NSError
            productErrorCodes = Self.errorCodes(error)
            productLoadResult = "Product request failed"
            productLoadMessage = "We couldn't load plans from the App Store. Check your connection and try again."
            logger.error("Product loading failed: \(failure.domain, privacy: .public) code \(failure.code)")
            products = []
        }
    }

    // MARK: - Purchasing

    func purchase(_ product: Product) async throws -> PurchaseOutcome {
        guard let userID = await APIClient.shared.userID, let token = UUID(uuidString: userID) else {
            throw StoreError.failedVerification
        }
        let result = try await product.purchase(options: [.appAccountToken(token)])

        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            try await mirror(verification)
            await transaction.finish()
            await refreshEntitlement()
            return .subscribed

        case .pending:
            // Ask-to-Buy or SCA. The Transaction.updates listener picks it up on approval.
            return .pending

        case .userCancelled:
            return .cancelled

        @unknown default:
            return .cancelled
        }
    }

    /// Restore Purchases, required on the paywall (CLAUDE.md §7.8).
    func restore() async {
        restoreError = nil
        do { try await AppStore.sync(); await refreshEntitlement() }
        catch { restoreError = "Purchases could not be restored. Check your connection and try again." }
    }

    // MARK: - Entitlement

    /// Recompute entitlement from StoreKit. Call on launch and on every foreground.
    func refreshEntitlement() async {
        var entitled = false

        for await result in Transaction.currentEntitlements {
            guard let transaction = try? checkVerified(result) else { continue }
            guard transaction.revocationDate == nil else { continue }
            if let expiry = transaction.expirationDate, expiry <= Date() { continue }
            if StoreProducts.all.contains(transaction.productID) {
                guard let userID = await APIClient.shared.userID,
                      transaction.appAccountToken?.uuidString.lowercased() == userID.lowercased() else { continue }
                do { try await mirror(result); entitled = true } catch { continue }
            }
        }

        isSubscribed = entitled
    }

    // MARK: - Private

    private func handle(_ result: VerificationResult<Transaction>) async {
        guard let transaction = try? checkVerified(result) else { return }
        guard (try? await mirror(result)) != nil else { return }
        await transaction.finish()
        await refreshEntitlement()
    }

    /// Never trust an `unverified` result (CLAUDE.md §7.8).
    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreError.failedVerification
        case .verified(let safe):
            return safe
        }
    }

    /// Push the signed transaction to the server so entitlement is enforceable there.
    /// A purchase is not finished until the server has acknowledged entitlement.
    /// Unfinished verified transactions are retried by StoreKit on a later launch.
    private func mirror(_ result: VerificationResult<Transaction>) async throws {
        guard let mirrorEntitlement else { throw StoreError.failedVerification }
        try await mirrorEntitlement(result.jwsRepresentation)
    }
}
