import SwiftUI

struct PurchaseDiagnosticsView: View {
    @Environment(StoreManager.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("These details help identify why plans aren't loading. No account information or purchase receipts are included.")
                        .font(Typography.body).foregroundStyle(Theme.textSecondary)
                    Text(store.purchaseDiagnosticReport)
                        .font(.system(.footnote, design: .monospaced))
                        .textSelection(.enabled)
                        .accessibilityIdentifier("purchaseDiagnosticReport")
                    Button(copied ? "Copied" : "Copy diagnostics") {
                        UIPasteboard.general.string = store.purchaseDiagnosticReport
                        copied = true
                    }.accessibilityIdentifier("copyPurchaseDiagnostics")
                    Button(store.isLoadingProducts ? "Checking App Store…" : "Retry loading plans") {
                        copied = false
                        Task { await store.loadProducts() }
                    }.disabled(store.isLoadingProducts)
                }.padding(24)
            }
            .foregroundStyle(Theme.text).appBackground()
            .navigationTitle("Purchase diagnostics")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
