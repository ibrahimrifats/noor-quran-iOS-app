import Foundation
import Security

/// Abstraction over Keychain storage so session persistence is unit-testable.
public protocol SecureStore: Sendable {
    func read(account: String) async throws -> Data?
    func write(account: String, data: Data) async throws
    func delete(account: String) async throws
}

/// Stores tokens in the iOS Keychain with `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`
/// so credentials never leave the device in backups.
public struct KeychainSecureStore: SecureStore {
    private let service: String

    public init(service: String = "com.noor.quran.auth") {
        self.service = service
    }

    public func read(account: String) async throws -> Data? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
        return result as? Data
    }

    public func write(account: String, data: Data) async throws {
        try await delete(account: account)
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData: data,
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }

    public func delete(account: String) async throws {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }
}

/// In-memory `SecureStore` for tests.
public actor InMemorySecureStore: SecureStore {
    private var items: [String: Data] = [:]

    public init() {}

    public func read(account: String) async throws -> Data? {
        items[account]
    }

    public func write(account: String, data: Data) async throws {
        items[account] = data
    }

    public func delete(account: String) async throws {
        items.removeValue(forKey: account)
    }
}
