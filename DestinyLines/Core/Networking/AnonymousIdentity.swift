import Foundation
import Security

/// The device's anonymous identity: a server-issued user id and the 256-bit secret that
/// proves ownership of it (CLAUDE.md §3).
///
/// This pair replaces the session Supabase Auth used to persist for us. It lives in the
/// Keychain rather than `UserDefaults` because it is a credential — anyone holding it can
/// read that user's readings and spend their entitlement.
///
/// `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`: the app needs it on a background
/// launch, so it cannot be `WhenUnlocked`; `ThisDeviceOnly` keeps it out of encrypted
/// backups and off other devices, which matches anonymous-only identity — a restored
/// backup gets a fresh identity rather than silently sharing one.
struct AnonymousIdentity: Equatable {
    let userID: String
    let deviceSecret: String
}

enum IdentityStore {
    private static let service = "app.destiny-lines.identity"
    private static let account = "anonymous"

    static func load() -> AnonymousIdentity? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let stored = try? JSONDecoder().decode(Stored.self, from: data)
        else { return nil }
        return AnonymousIdentity(userID: stored.userID, deviceSecret: stored.deviceSecret)
    }

    static func save(_ identity: AnonymousIdentity) {
        guard let data = try? JSONEncoder().encode(
            Stored(userID: identity.userID, deviceSecret: identity.deviceSecret)
        ) else { return }

        // Delete-then-add rather than SecItemUpdate: one path, and it cannot leave a
        // stale item behind if the attributes ever change.
        clear()
        let attributes: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        SecItemAdd(attributes as CFDictionary, nil)
    }

    static func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }

    private struct Stored: Codable {
        let userID: String
        let deviceSecret: String
    }
}
