import Foundation

/// 现场诊断报告只保存固定枚举、白名单错误域和数值，不保存原始通信、设备标识、账号或位置。
enum FieldPrivacy {
    static let formatVersion = 1

    static let sensitiveMarkers = ["APDU", "认证变量", "RKE 随机数", "keyId尾4", "回发 APDU"]

    private static let patterns: [String] = [
        #"[0-9A-Fa-f]{2}(?::[0-9A-Fa-f]{2}){4,}"#,
        #"\b[A-HJ-NPR-Z0-9]{17}\b"#,
        #"\b1[3-9][0-9]{9}\b"#,
        #"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"#,
        #"(?i)\b(?:apdu|vrnd|prnd|cardiv|k2|ks|kr|keyid|token|phone|mobile|vin)\b"#,
        #"(?i)\b[0-9a-f]{16,}\b"#,
        #"-?[0-9]{1,3}\.[0-9]{4,}\s*,\s*-?[0-9]{1,3}\.[0-9]{4,}"#,
        #"[京津沪渝冀豫云辽黑湘皖鲁新苏浙赣鄂桂甘晋蒙陕吉闽贵粤青藏川宁琼使领][A-Z][A-Z0-9]{5,6}"#,
        #"(?i)\b[A-Z]{2,}[-_][A-Z0-9]{2,}[-_][0-9]{3,}\b"#
    ]

    static func isSensitive(_ text: String) -> Bool {
        if sensitiveMarkers.contains(where: { text.contains($0) }) { return true }
        for pattern in patterns where text.range(of: pattern, options: .regularExpression) != nil {
            return true
        }
        return false
    }

    static func scrubLine(_ line: String) -> String? {
        isSensitive(line) ? nil : line
    }

    static func scrub(_ raw: String) -> String {
        raw.components(separatedBy: .newlines).compactMap(scrubLine).joined(separator: "\n")
    }

    private static let knownDomains: Set<String> = [
        "CB", "POSIX", "网络", "文件", "STORE", "系统", "超时", "异步", "本地", "未知", "无", "A", "B"
    ]

    /// 白名单错误域。nil 或空表示没有系统错误，显示“无”，不伪造 0 或 -1。
    static func domain(_ raw: String?) -> String {
        guard let raw, !raw.isEmpty else { return "无" }
        if knownDomains.contains(raw) { return raw }
        if raw.count <= 2, raw.range(of: #"^[A-Z]{1,2}$"#, options: .regularExpression) != nil {
            return raw
        }
        if raw.contains("CBError") || raw.localizedCaseInsensitiveContains("bluetooth") { return "CB" }
        if raw.contains("POSIX") { return "POSIX" }
        if raw.contains("URLError") { return "网络" }
        if raw.contains("Cocoa") { return "文件" }
        if raw.contains("RKStore") || raw == "STORE" { return "STORE" }
        if raw.localizedCaseInsensitiveContains("timeout") || raw.contains("超时") { return "超时" }
        if raw.localizedCaseInsensitiveContains("async") || raw == "异步" { return "异步" }
        return "未知"
    }

    static func codeText(_ code: Int?) -> String {
        code.map(String.init) ?? "无"
    }
}
