import Foundation
import Security

/// API 키를 키체인에 저장한다. 가능하면 App Group과 공유되는 키체인 접근 그룹을 사용하고,
/// 엔타이틀먼트가 없으면(예: 시뮬레이터/미서명 빌드) 앱 로컬 키체인으로 폴백한다.
struct KeychainStore {
    let service: String
    let account: String
    let accessGroup: String?

    init(service: String = AppConfig.keychainService,
         account: String = AppConfig.keychainAccount,
         accessGroup: String? = AppConfig.keychainAccessGroup) {
        self.service = service
        self.account = account
        self.accessGroup = accessGroup
    }

    func read() throws -> String? {
        if let accessGroup, let value = try? read(group: accessGroup) {
            return value
        }
        return try read(group: nil)
    }

    func save(_ value: String) throws {
        if let accessGroup, (try? save(value, group: accessGroup)) != nil {
            return
        }
        try save(value, group: nil)
    }

    func delete() throws {
        if let accessGroup {
            try? delete(group: accessGroup)
        }
        try delete(group: nil)
    }

    // MARK: - Private

    private func baseQuery(group: String?) -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        if let group {
            query[kSecAttrAccessGroup as String] = group
        }
        return query
    }

    private func read(group: String?) throws -> String? {
        var query = baseQuery(group: group)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        switch status {
        case errSecSuccess:
            guard let data = item as? Data else { return nil }
            return String(data: data, encoding: .utf8)
        case errSecItemNotFound:
            return nil
        default:
            throw KeychainError(status: status)
        }
    }

    private func save(_ value: String, group: String?) throws {
        SecItemDelete(baseQuery(group: group) as CFDictionary)

        var attributes = baseQuery(group: group)
        attributes[kSecValueData as String] = Data(value.utf8)
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock

        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError(status: status)
        }
    }

    private func delete(group: String?) throws {
        let status = SecItemDelete(baseQuery(group: group) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError(status: status)
        }
    }
}

enum KeychainError: LocalizedError {
    case missingEntitlement
    case unexpectedStatus(OSStatus)

    init(status: OSStatus) {
        self = status == errSecMissingEntitlement ? .missingEntitlement : .unexpectedStatus(status)
    }

    var errorDescription: String? {
        switch self {
        case .missingEntitlement:
            return "키체인 접근 권한이 없습니다. 서명 팀과 키체인 공유 엔타이틀먼트를 확인해 주세요."
        case .unexpectedStatus(let status):
            let message = SecCopyErrorMessageString(status, nil) as String? ?? "알 수 없는 오류"
            return "키체인 오류 \(status): \(message)"
        }
    }
}
