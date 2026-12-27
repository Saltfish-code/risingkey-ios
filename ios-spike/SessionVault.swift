import Foundation
import Security

// Keychain copy of the CAPI session so reopening the app does not need another SMS code.
enum SessionVault {
    private static let service = "com.risingkey.presence.session"
    private static let account = "capi"

    static func save(_ session: RisingKeyAPI.Session) {
        guard !session.tspToken.isEmpty else { return }
        let payload: [String: String] = [
            "deviceId": session.deviceId,
            "udid": session.udid,
            "capiToken": session.capiToken,
            "tspToken": session.tspToken,
            "userId": session.userId ?? "",
            "tenantCode": session.tenantCode,
            "vin": session.vin,
            "keyId": session.keyId
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload) else { return }
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                   kSecAttrService as String: service,
                                   kSecAttrAccount as String: account]
        SecItemDelete(base as CFDictionary)
        var add = base
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
    }

    static func load() -> [String: String]? {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecAttrService as String: service,
                                    kSecAttrAccount as String: account,
                                    kSecReturnData as String: true,
                                    kSecMatchLimit as String: kSecMatchLimitOne]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: String] else { return nil }
        return obj
    }

    static func clear() {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecAttrService as String: service,
                                    kSecAttrAccount as String: account]
        SecItemDelete(query as CFDictionary)
    }
}
