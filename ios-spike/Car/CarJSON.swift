import Foundation

/// 车控相关的动态 JSON 值。云端回执和 `application` 字段形状未完全确认，先用它收口，
/// 避免用 `[String: Any]` 跨模块传递。
enum CarJSON: Equatable {
    case string(String)
    case int(Int64)
    case double(Double)
    case bool(Bool)
    case array([CarJSON])
    case object([String: CarJSON])
    case null
}

extension CarJSON: Codable {
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Int64.self) {
            self = .int(value)
        } else if let value = try? container.decode(Double.self) {
            self = .double(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([CarJSON].self) {
            self = .array(value)
        } else if let value = try? container.decode([String: CarJSON].self) {
            self = .object(value)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "不支持的 JSON 值")
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let value): try container.encode(value)
        case .int(let value): try container.encode(value)
        case .double(let value): try container.encode(value)
        case .bool(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        case .null: try container.encodeNil()
        }
    }
}

extension CarJSON {
    static func parse(_ data: Data) -> CarJSON? {
        try? JSONDecoder().decode(CarJSON.self, from: data)
    }

    static func parse(_ text: String) -> CarJSON? {
        parse(Data(text.utf8))
    }

    /// 稳定排序的紧凑 JSON，用于请求体和指纹；键顺序不影响服务端解析。
    func encodedString() -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(self) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    var stringValue: String? {
        if case .string(let value) = self { return value }
        return nil
    }

    /// 云端 eventId / commandId 的文本形式。实车联调确认受理响应里的 `eventId` 是数字
    /// （如 `{"eventId":1798862944946}`），也有接口返回字符串，两种都要能读。
    /// `.string` 去空白后须非空；`.int` 直接转十进制；`.double` 仅接受有限整数且不越界。
    var receiptEventIdText: String? {
        switch self {
        case .string(let value):
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        case .int(let value):
            return String(value)
        case .double(let value):
            // 上界用 `< Double(Int64.max)`：Double(Int64.max) 实际是 2^63，转 Int64 会越界陷阱。
            guard value.isFinite, value.rounded() == value,
                  value >= Double(Int64.min), value < Double(Int64.max) else { return nil }
            return String(Int64(value))
        default:
            return nil
        }
    }

    var intValue: Int64? {
        switch self {
        case .int(let value): return value
        case .double(let value) where value.rounded() == value: return Int64(value)
        case .string(let value): return Int64(value)
        default: return nil
        }
    }

    var doubleValue: Double? {
        switch self {
        case .double(let value): return value
        case .int(let value): return Double(value)
        case .string(let value): return Double(value)
        default: return nil
        }
    }

    var boolValue: Bool? {
        switch self {
        case .bool(let value): return value
        case .int(let value): return value == 0 ? false : (value == 1 ? true : nil)
        case .string(let value):
            switch value.lowercased() {
            case "true", "1": return true
            case "false", "0": return false
            default: return nil
            }
        default: return nil
        }
    }

    var objectValue: [String: CarJSON]? {
        if case .object(let value) = self { return value }
        return nil
    }

    var arrayValue: [CarJSON]? {
        if case .array(let value) = self { return value }
        return nil
    }

    /// 只输出一层键的标量摘要，用于诊断和探测记录；不输出嵌套结构。
    var scalarSummary: String {
        guard let object = objectValue else { return encodedString() ?? "null" }
        return object.keys.sorted().map { key in
            let value = object[key] ?? .null
            switch value {
            case .string(let text): return "\(key)=\(text)"
            case .int(let number): return "\(key)=\(number)"
            case .double(let number): return "\(key)=\(number)"
            case .bool(let flag): return "\(key)=\(flag)"
            case .null: return "\(key)=null"
            case .array, .object: return "\(key)=…"
            }
        }.joined(separator: " ")
    }
}

extension CarJSON: ExpressibleByStringLiteral, ExpressibleByIntegerLiteral, ExpressibleByBooleanLiteral {
    init(stringLiteral value: String) { self = .string(value) }
    init(integerLiteral value: Int64) { self = .int(value) }
    init(booleanLiteral value: Bool) { self = .bool(value) }
}

/// 服务端消息脱敏：超过 60 字或含 16 位以上连续字母数字时只返回通用失败文案。
enum CarTextScrub {
    static func scrubbed(_ message: String?) -> String {
        guard let message else { return "" }
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count <= 60 else { return "服务返回失败" }
        var run = 0
        var maxRun = 0
        for scalar in trimmed.unicodeScalars {
            if CharacterSet.alphanumerics.contains(scalar) {
                run += 1
                maxRun = max(maxRun, run)
            } else {
                run = 0
            }
        }
        return maxRun >= 16 ? "服务返回失败" : trimmed
    }
}
