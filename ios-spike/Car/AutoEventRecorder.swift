import Foundation
import Combine

/// 0.102：自动记录里的单条事件。只存时间、分类、事件名与过滤后的短详情。
struct AutoEventRecord: Codable, Equatable, Identifiable {
    let id: String
    let at: Date
    let category: String
    let event: String
    let details: [String: String]
}

/// 0.102：App 运行期间常驻的自动记录器。
/// 只在有事件写入时同步原子落盘；条数与字节双上限，超出后滚动删除最旧记录。
/// 不记录账号、VIN、手机号、token、密钥。
final class AutoEventRecorder: ObservableObject {
    static let shared = AutoEventRecorder()

    static let maxEventsKey = "car.autoRecorder.maxEvents"
    static let maxBytesKey = "car.autoRecorder.maxBytes"
    static let defaultMaxEvents = 500
    static let defaultMaxBytes = 1_000_000
    static let minMaxEvents = 50
    static let maxMaxEvents = 5000
    static let minMaxBytes = 128 * 1024
    static let maxMaxBytes = 10_000_000
    static let fileName = "RisingKeyAutoEvents.json"

    @Published private(set) var records: [AutoEventRecord]

    @Published var maxEvents: Int {
        didSet {
            guard !isNormalizing else { return }
            let clamped = Self.clampEvents(maxEvents)
            if clamped != maxEvents {
                isNormalizing = true
                maxEvents = clamped
                isNormalizing = false
            }
            guard clamped != oldValue else { return }
            defaults.set(clamped, forKey: Self.maxEventsKey)
            enforceLimits()
            persist()
        }
    }

    @Published var maxBytes: Int {
        didSet {
            guard !isNormalizing else { return }
            let clamped = Self.clampBytes(maxBytes)
            if clamped != maxBytes {
                isNormalizing = true
                maxBytes = clamped
                isNormalizing = false
            }
            guard clamped != oldValue else { return }
            defaults.set(clamped, forKey: Self.maxBytesKey)
            enforceLimits()
            persist()
        }
    }

    private let defaults: UserDefaults
    private var isNormalizing = false

    private init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let storedEvents = defaults.object(forKey: Self.maxEventsKey) as? Int ?? Self.defaultMaxEvents
        let storedBytes = defaults.object(forKey: Self.maxBytesKey) as? Int ?? Self.defaultMaxBytes
        self.maxEvents = Self.clampEvents(storedEvents)
        self.maxBytes = Self.clampBytes(storedBytes)
        self.records = Self.loadRecords()
        let loadedCount = self.records.count
        enforceLimits()
        if self.records.count != loadedCount {
            persist()
        }
    }

    // MARK: - 上限与落盘路径

    static func clampEvents(_ value: Int) -> Int {
        min(maxMaxEvents, max(minMaxEvents, value))
    }

    static func clampBytes(_ value: Int) -> Int {
        min(maxMaxBytes, max(minMaxBytes, value))
    }

    /// 自动记录文件：Documents/RisingKeyAutoEvents.json（目录取不到时退回临时目录，不崩溃）。
    static var fileURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        return docs.appendingPathComponent(fileName)
    }

    // MARK: - 写入 / 清空

    /// 追加一条记录，按上限裁剪后立即同步原子写盘。
    func record(category: String, event: String, details: [String: String] = [:]) {
        let item = AutoEventRecord(id: UUID().uuidString,
                                   at: Date(),
                                   category: category,
                                   event: event,
                                   details: Self.sanitizedDetails(details))
        records.append(item)
        enforceLimits()
        persist()
    }

    func clear() {
        records.removeAll()
        persist()
    }

    // MARK: - 统计与导出

    var totalBytes: Int {
        Self.encodedSize(records)
    }

    var summaryText: String {
        let kb = Double(totalBytes) / 1024.0
        return "\(records.count) 条 · \(String(format: "%.1f", kb)) KB"
    }

    func exportJSON() -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(records),
              let text = String(data: data, encoding: .utf8) else { return "[]" }
        return text
    }

    /// 每行：ISO 时间 | category | event | key=value ...；按时间正序，details 键排序。
    func exportText() -> String {
        let formatter = ISO8601DateFormatter()
        return records.map { record in
            var parts = [formatter.string(from: record.at), record.category, record.event]
            for key in record.details.keys.sorted() {
                parts.append("\(key)=\(record.details[key] ?? "")")
            }
            return parts.joined(separator: " | ")
        }.joined(separator: "\n")
    }

    // MARK: - 裁剪与持久化

    private func enforceLimits() {
        let eventLimit = Self.clampEvents(maxEvents)
        if records.count > eventLimit {
            records.removeFirst(records.count - eventLimit)
        }
        guard !records.isEmpty else { return }

        let budget = Self.clampBytes(maxBytes)
        var total = Self.encodedSize(records)
        guard total > budget else { return }
        let itemSizes = records.map { Self.encodedSize([$0]) }
        var drop = 0
        // 至少保留最新一条：单条自身超上限时不再继续删。
        while drop < records.count - 1, total > budget {
            total -= itemSizes[drop] + 1
            drop += 1
        }
        if drop > 0 {
            records.removeFirst(drop)
        }
        // 兜底按实际编码大小再收紧，避免估算误差。
        while records.count > 1, Self.encodedSize(records) > budget {
            records.removeFirst()
        }
    }

    private func persist() {
        let url = Self.fileURL
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            let data = try Self.encodeStorage(records)
            try data.write(to: url, options: .atomic)
        } catch {
            // 落盘失败不影响内存里的记录；下次有写入时会再次尝试。
        }
    }

    private static func loadRecords() -> [AutoEventRecord] {
        let url = fileURL
        guard let data = try? Data(contentsOf: url), !data.isEmpty else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([AutoEventRecord].self, from: data)) ?? []
    }

    private static func encodeStorage(_ list: [AutoEventRecord]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(list)
    }

    private static func encodedSize(_ list: [AutoEventRecord]) -> Int {
        (try? encodeStorage(list))?.count ?? 0
    }

    // MARK: - 详情过滤

    private static let sensitiveKeyFragments = [
        "token", "secret", "password", "passwd", "authorization", "cookie",
        "session", "apikey", "api_key", "private", "vin", "phone", "mobile", "account"
    ]

    /// 键去空白并过滤明显敏感字段，值截断到 ≤400 字符。
    private static func sanitizedDetails(_ details: [String: String]) -> [String: String] {
        var clean: [String: String] = [:]
        for (rawKey, rawValue) in details {
            let key = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !key.isEmpty, key.count <= 40 else { continue }
            let lower = key.lowercased()
            if sensitiveKeyFragments.contains(where: { lower.contains($0) }) { continue }
            clean[key] = String(rawValue.prefix(400))
        }
        return clean
    }
}
