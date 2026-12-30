import Foundation
import Security

/// 0.86：已激活钥匙材料（ks/kr/keyId）与已知可用标定资料的 Keychain 持久化。
/// 仅用于本机恢复无感连接，不写日志、摘要或 UserDefaults；退出登录/清除钥匙时一并删除。
enum KeyVault {
    struct Record: Codable, Equatable {
        var userId: String
        var vin: String
        var keyId: String
        var ks: String
        var kr: String
        var calibrationModelToken: String?
        var auxiliaryInfo: [String: String]?
        /// 0.90：5 档感应距离标定资料（安全保存在 Keychain，键为 \"1\"…\"5\"）；旧记录缺省为 nil。
        var calibrationProfiles: [String: [String: String]]? = nil
    }

    private static let service = "com.risingkey.presence.key"
    private static let account = "active"

    static func save(_ record: Record) {
        guard !record.vin.isEmpty, !record.keyId.isEmpty, !record.ks.isEmpty, !record.kr.isEmpty,
              let data = try? JSONEncoder().encode(record) else { return }
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                   kSecAttrService as String: service,
                                   kSecAttrAccount as String: account]
        SecItemDelete(base as CFDictionary)
        var add = base
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
    }

    static func load() -> Record? {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecAttrService as String: service,
                                    kSecAttrAccount as String: account,
                                    kSecReturnData as String: true,
                                    kSecMatchLimit as String: kSecMatchLimitOne]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let record = try? JSONDecoder().decode(Record.self, from: data) else { return nil }
        return record
    }

    static func clear() {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecAttrService as String: service,
                                    kSecAttrAccount as String: account]
        SecItemDelete(query as CFDictionary)
    }
}

extension AuxiliaryInfo {
    var vaultFields: [String: String]? {
        var fields: [String: String] = [:]
        let pairs: [(String, String?)] = [
            ("signature", signature), ("personalizedData", personalizedData),
            ("phoneBrand", phoneBrand), ("phoneModel", phoneModel),
            ("calibrationData", calibrationData), ("calibrationDataSupp", calibrationDataSupp),
            ("signatureSupp", signatureSupp), ("sensitivityLevel", sensitivityLevel)
        ]
        for (key, value) in pairs {
            if let value, !value.isEmpty { fields[key] = value }
        }
        return fields.isEmpty ? nil : fields
    }

    static func fromVaultFields(_ fields: [String: String]?) -> AuxiliaryInfo? {
        guard let fields else { return nil }
        var dict: [String: Any] = [:]
        for (key, value) in fields where !value.isEmpty { dict[key] = value }
        return from(dict: dict, source: "vault")
    }
}
