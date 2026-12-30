import Foundation

/// 0.72：官方 AuxiliaryInfoJson / CalibrationAuxiliaryItem 的最小字段集。
/// 仅保存在本机内存（不写入日志、安全摘要或磁盘）；日志只记录“是否有数据/缺失原因”。
struct AuxiliaryInfo: Equatable {
    var signature: String = ""
    var personalizedData: String = ""
    var phoneBrand: String = ""
    var phoneModel: String = ""
    var calibrationData: String = ""
    var calibrationDataSupp: String?
    var signatureSupp: String?
    var sensitivityLevel: String?
    var source: String?

    static let defaultPersonalizedData = "00100111"
    static let knownKeys: Set<String> = [
        "signature", "personalizedData", "phoneBrand", "phoneModel", "calibrationData",
        "calibrationDataSupp", "signatureSupp", "auxiliaryInfoHex", "bleMac", "cardAtc",
        "calibrationLen", "sensitivityLevel"
    ]

    // MARK: - JSON 解析

    private static func scalarText(_ raw: Any?) -> String? {
        if let s = raw as? String {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? nil : t
        }
        if let n = raw as? NSNumber {
            return n.stringValue
        }
        return nil
    }

    static func from(dict: [String: Any], source: String? = nil) -> AuxiliaryInfo? {
        guard knownKeys.contains(where: { scalarText(dict[$0]) != nil }) else { return nil }
        var info = AuxiliaryInfo()
        info.signature = scalarText(dict["signature"]) ?? ""
        info.personalizedData = scalarText(dict["personalizedData"]) ?? ""
        info.phoneBrand = scalarText(dict["phoneBrand"]) ?? ""
        info.phoneModel = scalarText(dict["phoneModel"]) ?? ""
        info.calibrationData = scalarText(dict["calibrationData"]) ?? ""
        info.calibrationDataSupp = scalarText(dict["calibrationDataSupp"])
        info.signatureSupp = scalarText(dict["signatureSupp"])
        info.sensitivityLevel = scalarText(dict["sensitivityLevel"])
        info.source = source
        return info
    }

    private static func jsonObject(_ text: String) -> Any? {
        guard let data = text.data(using: .utf8) else { return nil }
        return try? JSONSerialization.jsonObject(with: data)
    }

    private static func dictionary(_ value: Any?) -> [String: Any]? {
        if let d = value as? [String: Any] { return d }
        if let s = value as? String, let obj = jsonObject(s) { return obj as? [String: Any] }
        return nil
    }

    /// 兼容 BaseResponse.data 为对象或 JSON 字符串；也兼容根对象直接就是数据。
    static func dataDict(from body: String) -> [String: Any]? {
        guard let root = jsonObject(body) else { return nil }
        if let r = root as? [String: Any] {
            if let d = dictionary(r["data"]) { return d }
            return r
        }
        return dictionary(root)
    }

    /// 从 `car/btk/downloadKey` 响应中取 `auxiliaryInfo`（官方 ActiveKeyJson.auxiliaryInfo，可能为对象或 JSON 字符串）。
    static func fromKeyResponse(body: String, keyId: String, vin: String) -> AuxiliaryInfo? {
        guard let data = dataDict(from: body) else { return nil }
        if let kr = data["kr"] as? [String: Any] {
            if let kid = kr["keyId"] as? String, !kid.isEmpty, kid != keyId { return nil }
            if let v = kr["vin"] as? String, !v.isEmpty, v.uppercased() != vin.uppercased() { return nil }
        }
        if let kid = data["keyId"] as? String, !kid.isEmpty, kid != keyId { return nil }
        for key in ["auxiliaryInfo", "auxiliary_info"] {
            if let d = dictionary(data[key]) {
                return from(dict: d, source: "keyResponse")
            }
        }
        return from(dict: data, source: "keyResponse")
    }

    /// 0.90：从 `car/btk/generate` 响应解析 5 档 `commonCalibrationData`（1 最近…5 最远），缺失字段用 base / 其他档补齐。
    static func calibrationProfiles(from body: String, base: AuxiliaryInfo?) -> [Int: AuxiliaryInfo] {
        guard let data = dataDict(from: body) else { return [:] }
        let direct = from(dict: data, source: "generate")
        var raw: [Int: AuxiliaryInfo] = [:]
        if let arr = data["commonCalibrationData"] as? [Any] {
            for item in arr {
                if let d = item as? [String: Any], let p = from(dict: d, source: "profile"),
                   let n = Int((p.sensitivityLevel ?? "").trimmingCharacters(in: .whitespaces)), (1...5).contains(n) {
                    raw[n] = p
                } else if let d = dictionary(item), let p = from(dict: d, source: "profile"),
                          let n = Int((p.sensitivityLevel ?? "").trimmingCharacters(in: .whitespaces)), (1...5).contains(n) {
                    raw[n] = p
                }
            }
        }
        guard !raw.isEmpty else { return [:] }
        var completed: [Int: AuxiliaryInfo] = [:]
        for (level, var p) in raw {
            if let base { p.fillMissing(from: base) }
            for other in raw.values { p.fillMissing(from: other) }
            if let direct { p.fillMissing(from: direct) }
            completed[level] = p
        }
        return completed
    }

    /// 从 `car/btk/generate` 响应中取默认档位（3）标定资料；缺失字段用 base 补齐。
    static func fromCalibrationResponse(body: String, base: AuxiliaryInfo?) -> AuxiliaryInfo? {
        guard let data = dataDict(from: body) else { return nil }
        let direct = from(dict: data, source: "generate")
        var profiles: [AuxiliaryInfo] = []
        if let arr = data["commonCalibrationData"] as? [Any] {
            for item in arr {
                if let d = item as? [String: Any], let p = from(dict: d, source: "profile") {
                    profiles.append(p)
                } else if let d = dictionary(item), let p = from(dict: d, source: "profile") {
                    profiles.append(p)
                }
            }
        }
        let level3 = profiles.first { ($0.sensitivityLevel ?? "").trimmingCharacters(in: .whitespaces) == "3" }
        let nearest: AuxiliaryInfo? = profiles.compactMap { p -> (Int, AuxiliaryInfo)? in
            guard let n = Int((p.sensitivityLevel ?? "").trimmingCharacters(in: .whitespaces)) else { return nil }
            return (abs(n - 3), p)
        }.min { $0.0 < $1.0 }?.1
        guard var result = level3 ?? direct ?? nearest ?? profiles.first else { return nil }
        if let base { result.fillMissing(from: base) }
        for profile in profiles { result.fillMissing(from: profile) }
        if let direct { result.fillMissing(from: direct) }
        return result
    }

    mutating func fillMissing(from other: AuxiliaryInfo) {
        if signature.isEmpty { signature = other.signature }
        if personalizedData.isEmpty { personalizedData = other.personalizedData }
        if phoneBrand.isEmpty { phoneBrand = other.phoneBrand }
        if phoneModel.isEmpty { phoneModel = other.phoneModel }
        if calibrationData.isEmpty { calibrationData = other.calibrationData }
        if (calibrationDataSupp ?? "").isEmpty { calibrationDataSupp = other.calibrationDataSupp }
        if (signatureSupp ?? "").isEmpty { signatureSupp = other.signatureSupp }
        if (sensitivityLevel ?? "").isEmpty { sensitivityLevel = other.sensitivityLevel }
    }

    // MARK: - 字节与校验

    static func hexData(_ raw: String) -> Data? {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, t.count % 2 == 0, t.allSatisfy({ $0.isHexDigit }),
              let d = Data(hexStr: t), !d.isEmpty else { return nil }
        return d
    }

    /// 官方 phoneBrand/phoneModel 存的是 ASCII 的十六进制；若后端直接给普通字符串则按 UTF-8 处理。
    static func textOrHexData(_ raw: String) -> Data? {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        if let d = hexData(t) { return d }
        let bytes = Data(t.utf8)
        return bytes.isEmpty ? nil : bytes
    }

    static func textFromHexOrASCII(_ raw: String) -> String? {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        if let d = hexData(t), let s = String(data: d, encoding: .utf8), !s.isEmpty { return s }
        return t
    }

    var phoneBrandText: String? { Self.textFromHexOrASCII(phoneBrand) }
    var phoneModelText: String? { Self.textFromHexOrASCII(phoneModel) }
    /// 0.87：标定/钥匙资料里的 personalizedData 是十六进制字节（如 "27"），而原厂标定请求与 80/10 需要 8 位二进制串（"00100111"）。
    /// 兼容两种输入：8 位 0/1 或 2 位十六进制；无法识别时回退原厂默认值。
    static func binaryPersonalized(_ raw: String) -> String? {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.count == 8, t.allSatisfy({ $0 == "0" || $0 == "1" }) { return t }
        if t.count == 2, let byte = UInt8(t, radix: 16) {
            let bits = String(byte, radix: 2)
            return String(repeating: "0", count: 8 - bits.count) + bits
        }
        return nil
    }

    var personalizedDataText: String {
        Self.binaryPersonalized(personalizedData) ?? Self.defaultPersonalizedData
    }

    var mobileTerminalMissingReason: String? {
        if signature.isEmpty { return "no_signature" }
        guard let sig = Self.hexData(signature) else { return "bad_signature" }
        if personalizedData.isEmpty { return "no_personalizedData" }
        guard let pers = Self.hexData(personalizedData) else { return "bad_personalizedData" }
        if phoneBrand.isEmpty { return "no_phoneBrand" }
        guard let brand = Self.textOrHexData(phoneBrand) else { return "bad_phoneBrand" }
        if phoneModel.isEmpty { return "no_phoneModel" }
        guard let model = Self.textOrHexData(phoneModel) else { return "bad_phoneModel" }
        if calibrationData.isEmpty { return "no_calibrationData" }
        guard let cal = Self.hexData(calibrationData) else { return "bad_calibrationData" }
        if cal.count > 255 || sig.count + pers.count + brand.count + model.count + 1 + cal.count > 255 {
            return "too_long"
        }
        return nil
    }

    var mobileTerminalReady: Bool { mobileTerminalMissingReason == nil }

    /// 官方 createMobileTerminalResponseCmd 的 TLV 值：signature ‖ personalizedData ‖ phoneBrand ‖ phoneModel ‖ 长度(1B) ‖ calibrationData
    var mobileTerminalBody: Data? {
        guard mobileTerminalMissingReason == nil,
              let sig = Self.hexData(signature), let pers = Self.hexData(personalizedData),
              let brand = Self.textOrHexData(phoneBrand), let model = Self.textOrHexData(phoneModel),
              let cal = Self.hexData(calibrationData) else { return nil }
        var body = Data()
        body.append(sig)
        body.append(pers)
        body.append(brand)
        body.append(model)
        body.append(UInt8(cal.count))
        body.append(cal)
        return body
    }

    var extraCalibrationMissingReason: String? {
        guard let ss = signatureSupp, !ss.isEmpty else { return "no_signatureSupp" }
        guard let sig = Self.hexData(ss) else { return "bad_signatureSupp" }
        guard let cs = calibrationDataSupp, !cs.isEmpty else { return "no_calibrationDataSupp" }
        guard let cal = Self.hexData(cs) else { return "bad_calibrationDataSupp" }
        if sig.count + cal.count > 255 { return "too_long" }
        return nil
    }

    var extraCalibrationReady: Bool { extraCalibrationMissingReason == nil }

    var extraCalibrationBody: Data? {
        guard extraCalibrationMissingReason == nil,
              let ss = signatureSupp, let sig = Self.hexData(ss),
              let cs = calibrationDataSupp, let cal = Self.hexData(cs) else { return nil }
        return sig + cal
    }

    static func isExtraCalibrationRequest(_ valueHex: String) -> Bool {
        let v = valueHex.lowercased()
        return v == "04" || v.hasPrefix("04") || v.hasPrefix("0304")
    }
}
