import Foundation
import CoreFoundation

// Public widget IDs configure the page. Keep validation values transient.
enum SMSVerification {
    static let widgetID = "bac27f5655674a3ebf31d61ad02a2a3a"
    // All three answer Yidun getconf; the other two also appear in the official 4.3.2 APK.
    static let candidates = [widgetID, "9bf804b38df4489bb1cf95901e6f7679", "b4800c43901c4113856a95938560ae0a"]

    static func payload(encryptedMobile: String, validation: String, captchaId: String = widgetID) -> [String: String] {
        var out = ["mobilePhone": encryptedMobile, "NECaptchaValidate": validation]
        if captchaId != widgetID { out["captchaId"] = captchaId }
        return out
    }
}

// One user action owns one result. A late callback must not consume a newer attempt.
struct VerificationAttempt {
    private(set) var id: UUID?

    mutating func begin() {
        id = UUID()
    }

    mutating func cancel() {
        id = nil
    }

    mutating func consume(_ candidate: UUID) -> Bool {
        guard id == candidate else { return false }
        id = nil
        return true
    }
}

enum LoginForm {
    static func body(payload: [String: Any], timestamp: String) throws -> Data {
        let json = try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys, .withoutEscapingSlashes])
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        guard let text = String(data: json, encoding: .utf8),
              let value = text.addingPercentEncoding(withAllowedCharacters: allowed),
              !timestamp.isEmpty, timestamp.utf8.allSatisfy({ (48...57).contains($0) }) else {
            throw URLError(.badURL)
        }
        return Data("data=\(value)&brandCode=4&timestamp=\(timestamp)".utf8)
    }
}

enum LoginStage: Equatable {
    case idle, codeSent, awaitingExchange, ready

    static func validPhone(_ value: String) -> Bool {
        value.utf8.count == 11 && value.utf8.allSatisfy { (48...57).contains($0) }
    }

    func canLogin(code: String) -> Bool {
        self == .codeSent && !code.isEmpty && code.utf8.allSatisfy { (48...57).contains($0) }
    }

    func sessionExpired(status: Int) -> Bool {
        status == 401 && (self == .awaitingExchange || self == .ready)
    }

    func requestFailure(timedOut: Bool) -> String {
        let reason = timedOut ? "请求超时" : "请求失败，请检查网络"
        switch self {
        case .awaitingExchange: return reason + "，请重试凭证交换"
        case .codeSent: return reason + "，请重新输入验证码后重试"
        default: return reason + "，请重试"
        }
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
        string(field, in: data)
    }

    private func string(_ field: String, in object: [String: Any]) -> String? {
        guard let value = object[field] as? String,
              value.rangeOfCharacter(from: .controlCharacters) == nil,
              !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return value
    }

    // Only quick-login fields can fall back to loginData (reverse/llI0.java).
    private var loginData: [String: Any] {
        data["loginData"] as? [String: Any] ?? [:]
    }

    var credential: String? {
        string("token") ?? string("accessToken")
            ?? string("token", in: loginData) ?? string("accessToken", in: loginData)
    }

    var tenantCode: String? {
        string("tenantCode") ?? string("tenantCode", in: loginData)
    }

    var userId: String? {
        string("userId") ?? string("userId", in: loginData)
    }

    private static let smsMessageKeys = ["msg","message","desc","err_msg","err_message","errMsg","errMessage","errorMsg","respMsg","errorMessage","err_desc","error_description","errorDesc","errDesc","description","sub_msg","subMsg","detail","reason","tips","hint","returnMsg","resultMsg","rspMsg","resp_msg","error_msg"]

    // Local display only. Reject identifiers, links, numbers and mixed payloads.
    // Server message with long identifiers masked, for local diagnostics only.
    static func hint(_ body: String) -> String? {
        guard let root = try? JSONSerialization.jsonObject(with: Data(body.utf8)) as? [String: Any] else { return nil }
        if let err = root["err_resp"] as? [String: Any], let msg = err["msg"] as? String, !msg.isEmpty {
            return maskMessage(msg)
        }
        for key in ["message", "msg", "errMsg"] {
            if let raw = root[key] as? String, !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return maskMessage(raw)
            }
        }
        return nil
    }

    private static func maskMessage(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let masked = trimmed.replacingOccurrences(of: #"[A-Za-z0-9]{12,}"#, with: "*", options: .regularExpression)
        return String(masked.prefix(60))
    }

    // Diagnostics: key names only, never values.
    static func shape(_ body: String) -> String {
        guard let root = try? JSONSerialization.jsonObject(with: Data(body.utf8)) as? [String: Any] else {
            return "非JSON(len \(body.count))"
        }
        func keys(_ obj: [String: Any]) -> String {
            obj.keys.sorted().prefix(12).joined(separator: ",")
        }
        var out = "根[" + keys(root) + "]"
        let d = root["data"]
        if let obj = d as? [String: Any] {
            out += " data[" + keys(obj) + "]"
        } else if let arr = d as? [Any] {
            out += " data[arr\(arr.count)]"
            if let first = arr.first as? [String: Any] { out += "[" + keys(first) + "]" }
            if let first = arr.first as? String, let obj = try? JSONSerialization.jsonObject(with: Data(first.utf8)) as? [String: Any] {
                out += "[" + keys(obj) + "]"
            }
        } else if let s = d as? String {
            if let obj = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [String: Any] {
                out += " dataStr[" + keys(obj) + "]"
            } else {
                out += " dataStr(len \(s.count))"
            }
        } else if d == nil || d is NSNull {
            out += " data=null"
        } else {
            out += " data<其他类型>"
        }
        if let code = root["code"] as? NSNumber { out += " code=\(code.stringValue)" }
        if let code = root["code"] as? String, code.count <= 12 { out += " code=\(code)" }
        if let extra = root["extraData"] as? [String: Any] { out += " extra[" + keys(extra) + "]" }
        return out
    }

    // Find a token field at any depth, including a JSON string in data.
    static func findString(_ field: String, in body: String) -> String? {
        guard let root = try? JSONSerialization.jsonObject(with: Data(body.utf8)) else { return nil }
        func walk(_ value: Any) -> String? {
            if let dict = value as? [String: Any] {
                if let s = dict[field] as? String,
                   !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return s }
                for (_, v) in dict { if let f = walk(v) { return f } }
            } else if let arr = value as? [Any] {
                for v in arr { if let f = walk(v) { return f } }
            } else if let s = value as? String,
                      let obj = try? JSONSerialization.jsonObject(with: Data(s.utf8)) {
                return walk(obj)
            }
            return nil
        }
        return walk(root)
    }

    static func localSMSExplanation(_ body: String) -> String? {
        guard let root = try? JSONSerialization.jsonObject(with: Data(body.utf8)) as? [String: Any] else { return nil }
        for source in [root["err_resp"] as? [String: Any] ?? [:], root, root["data"] as? [String: Any] ?? [:]] {
            for key in smsMessageKeys {
                guard let raw = source[key] as? String else { continue }
                let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                if (2...64).contains(text.count), text.range(of: #"^[\u4E00-\u9FFF，。！？、；： （）]+$"#, options: .regularExpression) != nil {
                    return text
                }
            }
        }
        return nil
    }

    // Allow only short machine codes from named error fields, never raw server prose.
    private static func smsError(_ root: [String: Any]) -> String? {
        let nested = root["err_resp"] as? [String: Any]
        guard nested != nil || root["err_code"] != nil || root["errCode"] != nil else { return nil }
        var fields = [nested ?? [:], root]
        if let data = root["data"] as? [String: Any] { fields.append(data) }
        var safeCode: String?
        var messages: [String] = []
        for item in fields {
            for key in ["err_code", "errCode", "errorCode", "code", "resultCode", "respCode"] {
                guard safeCode == nil, let raw = item[key] else { continue }
                let code: String
                if let s = raw as? String { code = s.trimmingCharacters(in: .whitespacesAndNewlines) }
                else if let n = raw as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID() { code = n.stringValue }
                else { continue }
                if code.range(of: #"^(?:-?[0-9]{1,9}|[A-Za-z]{1,5}[-_]?[0-9]{1,8})$"#, options: .regularExpression) != nil {
                    safeCode = code
                }
            }
            for key in smsMessageKeys {
                if let message = item[key] as? String { messages.append(message.lowercased()) }
            }
        }
        if nested == nil && ["0","00","0000","000000","200"].contains(safeCode ?? "") { return nil }
        let groups: [(String,[String])] = [
            ("请求频率或次数", ["频繁","次数","上限","限流","too many","rate limit"]),
            ("图形验证", ["易盾","图形","滑块","人机","captcha"]),
            ("手机号格式", ["手机号格式","手机号码格式","手机号码不正确","invalid phone"]),
            ("请求签名", ["签名","验签","signature"]),
            ("请求时间", ["时间戳","timestamp"]),
            ("请求参数", ["参数","parameter"]),
            ("身份或权限", ["权限","授权","认证","unauthorized"]),
            ("验证码（类型未说明）", ["验证码","校验码","verification code"]),
            ("短信服务", ["短信","sms"]),
            ("客户端版本", ["版本","升级","version"]),
            ("账号状态", ["账号","帐号","账户","注册","冻结"]),
            ("设备状态", ["设备","device"]),
            ("安全校验", ["安全","风险","风控","risk"]),
            ("服务暂不可用", ["不可用","维护","停止服务","unavailable"]),
            ("系统繁忙", ["繁忙","稍后再试","系统异常"])
        ]
        let combined = messages.joined(separator: " ")
        let hint = groups.first { group in group.1.contains { combined.contains($0) } }?.0
        let codeText = safeCode.map { "错误码 " + $0 } ?? "无可显示错误码"
        let hasMessage = messages.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let generic = messages.contains { $0.trimmingCharacters(in: .whitespacesAndNewlines) == "校验失败" }
        let fallback = generic ? "校验失败（服务端未说明哪一项）" : (hasMessage ? "原因未识别（有文字提示）" : "原因未识别（未找到文字提示）")
        let reason = hint.map { "提示涉及" + $0 } ?? fallback
        return "业务错误 · \(codeText) · " + reason
    }
    static func smsOutcome(status: Int, body: String) -> String {
        let prefix = "HTTP \(status) · "
        guard (200..<300).contains(status) else {
            switch status {
            case 429: return prefix + "请求过于频繁，请稍后再试"
            case 401, 403: return prefix + "服务端拒绝请求"
            case 500...599: return prefix + "服务端异常"
            default: return prefix + "请求未成功"
            }
        }
        guard let root = try? JSONSerialization.jsonObject(with: Data(body.utf8)) as? [String: Any]
        else { return prefix + "响应格式无法识别" }
        let parsed = LoginReply(status: status, body: body)
        if parsed?.sent != true, let problem = smsError(root) { return prefix + problem }
        guard let reply = parsed else {
            return prefix + (root["data"] == nil ? "缺少 data" : "无法解析 data")
        }
        if reply.sent { return prefix + "服务端已确认发送" }
        guard let flag = reply.data["isSend"] ?? reply.data["send"] else { return prefix + "缺少 isSend" }
        if let number = flag as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() {
            return prefix + "服务端返回未发送"
        }
        if (flag as? String)?.lowercased() == "false" { return prefix + "服务端返回未发送" }
        return prefix + "isSend 格式未识别"
    }

    var sent: Bool {
        // reverse/o0/llI0.java reads data.isSend, then falls back to data.send.
        func flag(_ value: Any?) -> Bool {
            if let number = value as? NSNumber {
                return CFGetTypeID(number) == CFBooleanGetTypeID() && number.boolValue
            }
            return (value as? String)?.lowercased() == "true"
        }
        return flag(data["isSend"]) || flag(data["send"])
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

// MARK: - Offline provisioning policy (no transport or SDK)

struct ProvisioningScope: Hashable {
    let account: UUID
    let vehicle: UUID
    let device: UUID
}

/// Keep one gate per scope on a serial executor. Only a fresh, authoritative
/// observation may resolve uncertainty. Login success alone is insufficient.
final class ProvisioningGate {
    enum State: Equatable {
        case unknown, unprovisioned, provisioning, provisioned, invalid
    }

    enum Confirmation {
        case absent, installedAndReady, revoked
    }

    let scope: ProvisioningScope
    private(set) var state = State.unknown
    private(set) var pendingID: UUID?
    private(set) var revision = UUID()
    private var retryAfter: TimeInterval = 0

    init(scope: ProvisioningScope) {
        self.scope = scope
    }

    /// Capture revision before checking status. Reject late or cross-scope replies.
    func confirm(_ result: Confirmation, for target: ProvisioningScope, revision expected: UUID) {
        guard scope == target, revision == expected else { return }
        switch result {
        case .absent: state = .unprovisioned
        case .installedAndReady: state = .provisioned
        case .revoked: state = .invalid
        }
        pendingID = nil
        revision = UUID()
    }

    /// Monotonic seconds. The ID identifies one intent, never a retry permit.
    func begin(uptime: TimeInterval) -> UUID? {
        guard state == .unprovisioned, uptime.isFinite, uptime >= retryAfter else { return nil }
        let id = UUID()
        pendingID = id
        retryAfter = uptime + 60
        state = .provisioning
        revision = UUID()
        return id
    }

    func lostResponse(for id: UUID) {
        guard state == .provisioning, id == pendingID else { return }
        state = .unknown
        revision = UUID()
    }
}

/// Future adapter must use Keychain WhenUnlockedThisDeviceOnly, no sync or
/// plaintext fallback. Never expose material to logs, reports or export.
protocol ProvisioningKeychain {
    associatedtype SDKHandle
    func importIntoKeychain(_ material: Data, for scope: ProvisioningScope) throws
    func handle(for scope: ProvisioningScope) throws -> SDKHandle
    func removeLocalMaterial(for scope: ProvisioningScope) throws
}

enum LoginStep: String, CaseIterable {
    case slider = "滑块验证"
    case send = "短信发送"
    case login = "短信登录"
    case swap = "凭证交换"
    case queryKey = "钥匙查询"
    case downloadKey = "钥匙下载"

    // Only fixed copy reaches the UI. Never include a response body or SDK error.
    var guidance: String {
        switch self {
        case .slider: return "滑块验证未完成，未发送短信。可点「获取验证码」重新验证。"
        case .send: return "短信发送未确认。请先查收，勿连续发送。若无法登录，倒计时结束后再重新验证。"
        case .login: return "短信登录失败。请核对并重新输入有效验证码，过期后重新获取。"
        case .swap: return "凭证交换失败。可手动重试凭证交换，无需重发短信。"
        case .queryKey: return "钥匙查询失败。请核对车辆和授权，可手动重试只读查询。"
        case .downloadKey: return "钥匙下载结果未确认，未确认车辆连接。请勿重复下载，先在官方应用核实钥匙状态，再重新查询。"
        }
    }
}

struct LoginIdentity: Equatable {
    let phone: String
    let vin: String
    let device: String

    init(phone: String, vin: String, device: String) {
        self.phone = phone
        self.vin = vin.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        self.device = device
    }

    func requiresLogout(comparedTo previous: Self) -> Bool { self != previous }
}

struct VehicleChoice: Identifiable, Equatable {
    let vin: String
    let label: String
    var id: String { vin }
}

extension LoginReply {
    // Collect vehicle entries (objects with a 17-character VIN) from getUserVehiclesV2.
    static func vehicles(from body: String) -> [VehicleChoice] {
        guard let root = try? JSONSerialization.jsonObject(with: Data(body.utf8)) else { return [] }
        var seen = Set<String>()
        var out: [VehicleChoice] = []
        func walk(_ value: Any) {
            if let dict = value as? [String: Any] {
                if let vin = dict["vin"] as? String {
                    let up = vin.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                    if up.count == 17, !seen.contains(up) {
                        seen.insert(up)
                        let model = (dict["saleModelName"] as? String) ?? ""
                        let plate = (dict["licensePlate"] as? String) ?? ""
                        let name = [model, plate].filter { !$0.isEmpty }.joined(separator: " · ")
                        let label = (name.isEmpty ? "车辆" : name) + "（VIN 尾号 " + String(up.suffix(4)) + "）"
                        out.append(VehicleChoice(vin: up, label: label))
                    }
                }
                for (_, v) in dict { walk(v) }
            } else if let arr = value as? [Any] {
                for v in arr { walk(v) }
            } else if let s = value as? String, let obj = try? JSONSerialization.jsonObject(with: Data(s.utf8)) {
                walk(obj)
            }
        }
        walk(root)
        return out
    }
}
