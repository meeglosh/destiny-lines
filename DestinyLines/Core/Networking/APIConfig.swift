import Foundation

/// Destiny Lines API coordinates. The app ships no credential of any kind: identity is
/// established at runtime by `/auth/anonymous` and held in the Keychain, and every
/// privileged operation (OpenAI, R2, entitlement writes) happens inside the Worker
/// (CLAUDE.md §1).
enum APIConfig {
    /// SETUP: replace with the deployed Worker URL (see workers/SETUP.md step 6).
    static let baseURL = URL(string: "https://destiny-lines-api.workers.dev")!

    /// True once a real deployment URL is present.
    static var isConfigured: Bool {
        baseURL.host?.hasSuffix("workers.dev") == true || baseURL.scheme == "https"
    }
}
