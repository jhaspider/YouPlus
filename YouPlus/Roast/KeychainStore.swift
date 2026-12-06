import Foundation
import Security

/// Small abstraction over the iOS Keychain. The two Roast-mode API keys are
/// the only secrets You+ stores. Keys **never** appear in code, Info.plist,
/// a test, or a commit (CLAUDE.md "Stack").
enum KeychainStore {
    enum Key: String, CaseIterable {
        case claudeAPIKey = "youplus.claude.api.key.v1"
        case giphyAPIKey  = "youplus.giphy.api.key.v1"
    }

    /// Swappable backend. Production uses the real Keychain; tests swap in
    /// `MemorySecretStore` so no real device Keychain is touched.
    static var backend: SecretStore = KeychainBackend()

    static func set(_ value: String?, for key: Key) throws {
        try backend.set(value, for: key.rawValue)
    }

    static func get(_ key: Key) -> String? {
        backend.get(key.rawValue)
    }

    static func hasValue(for key: Key) -> Bool {
        let value = backend.get(key.rawValue)
        return !(value?.isEmpty ?? true)
    }
}

protocol SecretStore {
    func set(_ value: String?, for key: String) throws
    func get(_ key: String) -> String?
}

enum KeychainError: Error, Equatable {
    case unexpectedStatus(OSStatus)
}

/// Generic-password Keychain-backed store. Keys use
/// `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` so they stay with
/// this device and aren't synced to iCloud.
struct KeychainBackend: SecretStore {
    func set(_ value: String?, for key: String) throws {
        if let value, !value.isEmpty {
            let data = Data(value.utf8)
            // Upsert: delete first (ignores not-found), then add.
            SecItemDelete(baseQuery(for: key) as CFDictionary)
            var attributes = baseQuery(for: key)
            attributes[kSecValueData as String] = data
            attributes[kSecAttrAccessible as String] =
                kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            let status = SecItemAdd(attributes as CFDictionary, nil)
            if status != errSecSuccess {
                throw KeychainError.unexpectedStatus(status)
            }
        } else {
            let status = SecItemDelete(baseQuery(for: key) as CFDictionary)
            if status != errSecSuccess && status != errSecItemNotFound {
                throw KeychainError.unexpectedStatus(status)
            }
        }
    }

    func get(_ key: String) -> String? {
        var query = baseQuery(for: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func baseQuery(for key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.youplus.roastwriter",
            kSecAttrAccount as String: key
        ]
    }
}

/// In-memory store for tests. Thread-unsafe by design — tests are serial.
final class MemorySecretStore: SecretStore {
    private var values: [String: String] = [:]

    func set(_ value: String?, for key: String) throws {
        if let value, !value.isEmpty {
            values[key] = value
        } else {
            values.removeValue(forKey: key)
        }
    }

    func get(_ key: String) -> String? { values[key] }
}
