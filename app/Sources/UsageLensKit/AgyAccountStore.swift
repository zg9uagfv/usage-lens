import Foundation
import LocalAuthentication
import Security

/// App 自有 AGY 钥匙串读写抽象：生产环境走 macOS login Keychain（`dev.usage-lens.agy` / `oauth-account`），
/// 单元测试可注入内存实现，避免触碰宿主机真实钥匙串。
public protocol AgyAppOwnedKeychainStorage: Sendable {
    func loadData() -> Data?
    func saveData(_ data: Data) throws
    func deleteData() throws
}

public struct SystemAgyAppOwnedKeychainStorage: AgyAppOwnedKeychainStorage {
    public static let service = "dev.usage-lens.agy"
    public static let account = "oauth-account"

    public init() {}

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.service,
            kSecAttrAccount as String: Self.account,
            kSecUseAuthenticationContext as String: KeychainInteractionGuard.nonInteractiveContext(),
        ]
    }

    internal func buildReadQuery() -> [String: Any] {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        return query
    }

    public func loadData() -> Data? {
        guard !KeychainInteractionGuard.isInteractiveInProgress else { return nil }
        KeychainInteractionGuard.disableUserInteraction()
        let query = buildReadQuery()

        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              !data.isEmpty else {
            return nil
        }
        return data
    }

    public func saveData(_ data: Data) throws {
        let status = KeychainInteractionGuard.upsertAppOwnedItem(baseQuery: baseQuery, value: data)
        guard status == errSecSuccess else {
            throw AgyAccountStoreError.keychain(status)
        }
    }

    public func deleteData() throws {
        KeychainInteractionGuard.disableUserInteraction()
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw AgyAccountStoreError.keychain(status)
        }
    }
}

public final class InMemoryAgyAppOwnedKeychainStorage: AgyAppOwnedKeychainStorage, @unchecked Sendable {
    private let lock = NSLock()
    private var data: Data?
    private var _loadCount = 0
    private var _saveCount = 0
    private var _deleteCount = 0

    public init(initialData: Data? = nil) {
        self.data = initialData
    }

    public var loadCount: Int {
        lock.withLock { _loadCount }
    }

    public var saveCount: Int {
        lock.withLock { _saveCount }
    }

    public var deleteCount: Int {
        lock.withLock { _deleteCount }
    }

    public func loadData() -> Data? {
        lock.withLock {
            _loadCount += 1
            return data
        }
    }

    public func saveData(_ data: Data) throws {
        lock.withLock {
            _saveCount += 1
            self.data = data
        }
    }

    public func deleteData() throws {
        lock.withLock {
            _deleteCount += 1
            self.data = nil
        }
    }
}

public enum AgyAccountStoreError: LocalizedError, Equatable {
    case keychain(OSStatus)

    public var errorDescription: String? {
        switch self {
        case .keychain(let status):
            L10n.keychainAccessError(status)
        }
    }
}
