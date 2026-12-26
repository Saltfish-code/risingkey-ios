import Foundation
import CoreFoundation

enum LoginStage {
    case idle, codeSent, awaitingExchange, ready

    static func validPhone(_ value: String) -> Bool {
        value.utf8.count == 11 && value.utf8.allSatisfy { (48...57).contains($0) }
    }

    func canLogin(code: String) -> Bool {
        self == .codeSent && !code.isEmpty && code.utf8.allSatisfy { (48...57).contains($0) }
    }

    static func remaining(_ interval: TimeInterval) -> Int {
        max(0, Int(ceil(interval)))
    }
}

struct LoginReply {
    private let data: [String: Any]

    init?(status: Int, body: String) {
        guard (200..<300).contains(status),
              let root = try? JSONSerialization.jsonObject(with: Data(body.utf8)) as? [String: Any],
              let payload = root["data"] else { return nil }
        if let text = payload as? String {
            guard let decoded = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] else { return nil }
            data = decoded
        } else if let object = payload as? [String: Any] {
            data = object
        } else { return nil }
    }

    func string(_ field: String) -> String? {
        guard let value = data[field] as? String,
              !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return value
    }

    var credential: String? { string("token") ?? string("accessToken") }

    var sent: Bool {
        let flag = data["isSend"]
        if let number = flag as? NSNumber {
            return CFGetTypeID(number) == CFBooleanGetTypeID() && number.boolValue
        }
        return (flag as? String)?.lowercased() == "true"
    }

    func keyMaterial(id: String, vin: String) -> (ks: String, krHex: String)? {
        guard let kr = data["kr"] as? [String: Any], kr["keyId"] as? String == id,
              kr["vin"] == nil || (kr["vin"] as? String)?.uppercased() == vin,
              let ks = string("ks"), ks.count == 32, ks.allSatisfy({ $0.isHexDigit }),
              let hex = string("krHex"), hex.count.isMultiple(of: 2),
              hex.allSatisfy({ $0.isHexDigit }) else { return nil }
        return (ks, hex)
    }
}
