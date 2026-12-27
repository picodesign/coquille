import Foundation
import Security

// MARK: - Trousseau

/// Le trousseau du Mac : la clé n’est jamais écrite ailleurs.
enum Keychain {
    static let service = "local.coquille.cle"
    nonisolated(unsafe) static var enabled = true         // coupé pour les planches de contrôle
    nonisolated(unsafe) private static var cache: [String: String] = [:]

    static func get(_ account: String) -> String? {
        guard enabled else { return nil }
        if let c = cache[account] { return c.isEmpty ? nil : c }
        let q: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: account,
                                  kSecReturnData: true, kSecMatchLimit: kSecMatchLimitOne]
        var out: CFTypeRef?
        let v = SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess ? (out as? Data).flatMap { String(data: $0, encoding: .utf8) } : nil
        cache[account] = v ?? ""
        return v
    }
    /// Faux si le trousseau a refusé la clé.
    static func set(_ value: String, _ account: String) -> Bool {
        guard enabled else { return false }
        delete(account)
        let q: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: account,
                                  kSecAttrLabel: "Coquille, clé \(account)", kSecValueData: Data(value.utf8)]
        guard SecItemAdd(q as CFDictionary, nil) == errSecSuccess else { return false }
        cache[account] = value
        return true
    }
    static func delete(_ account: String) {
        guard enabled else { return }
        let q: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: account]
        SecItemDelete(q as CFDictionary)
        cache[account] = ""
    }
}
