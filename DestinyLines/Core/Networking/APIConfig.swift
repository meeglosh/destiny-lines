import Foundation

/// Destiny Lines API coordinates. The app ships no credential of any kind: identity is
/// established at runtime by `/auth/anonymous` and held in the Keychain, and every
/// privileged operation (OpenAI, R2, entitlement writes) happens inside the Worker
/// (CLAUDE.md §1).
///
/// The Worker lives in the GAPCO Cloudflare account (`db5999b7…`), alongside the
/// `destiny-lines-palms` R2 bucket it binds. Deployed from `workers/`; see
/// `workers/SETUP.md`.
enum APIConfig {
    static let baseURL = URL(string: "https://destiny-lines-api.dry-base-037d.workers.dev")!
}
