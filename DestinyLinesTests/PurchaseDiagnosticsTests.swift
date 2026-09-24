import XCTest
@testable import DestinyLines

@MainActor
final class PurchaseDiagnosticsTests: XCTestCase {
    func testEmptyCatalogIsDistinctFromRequestFailure() async {
        let store = StoreManager(productLoader: { [] })
        await store.loadProducts()
        XCTAssertEqual(store.productLoadResult, "Apple returned 0 of 2 plans")
        XCTAssertEqual(store.productErrorCodes, "None")
        XCTAssertTrue(store.purchaseDiagnosticReport.contains("com.destinylines.premium.monthly"))
        XCTAssertFalse(store.isLoadingProducts)
    }

    func testUnderlyingErrorCodesExcludeSensitiveDetails() async {
        let underlying = NSError(domain: NSURLErrorDomain, code: -1009, userInfo: [NSLocalizedDescriptionKey: "SECRET_ACCOUNT"])
        let outer = NSError(domain: "StoreKitError", code: 7, userInfo: [NSUnderlyingErrorKey: underlying, "receipt": "SECRET_RECEIPT"])
        let store = StoreManager(productLoader: { throw outer })
        await store.loadProducts()
        XCTAssertEqual(store.productLoadResult, "Product request failed")
        XCTAssertEqual(store.productErrorCodes, "StoreKitError (7) -> NSURLErrorDomain (-1009)")
        XCTAssertFalse(store.purchaseDiagnosticReport.contains("SECRET"))
        XCTAssertFalse(store.isLoadingProducts)
    }
}
