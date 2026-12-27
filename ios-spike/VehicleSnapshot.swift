import Foundation

/// Normalized, read-only import. Field meanings follow VehicleStatus.java in the reference project.
/// An event match does not prove success. A cached lock value does not describe handle position.
struct VehicleSnapshot: Decodable {
    struct Lock: Decodable {
        let vehLockingState: Int?
        let eventTime: Int64?
        var locked: Bool? {
            switch vehLockingState {
            case 2, 3, 4: return true
            case 0, 1: return false
            default: return nil
            }
        }
    }
    struct Submission: Decodable { let eventId: String }
    struct Outcome: Decodable {
        struct State: Decodable {
            struct Value: Decodable {
                let state: Int?
                init(from decoder: Decoder) throws {
                    state = try VehicleFields(decoder).integer("state")
                }
            }
            let controlResult: Value?
        }
        let eventId: String
        let status: State?
    }
    struct Period: Decodable {
        let bmsPackSocDsp: Double?
        let bmsPackSoc: Double?
        let imcuVehElecRng: Double?
        let acInCarTemperature: Double?
        let outsideCarTemperature: Double?
        func display(_ value: Double?, _ range: ClosedRange<Double>, _ suffix: String) -> String {
            guard let value, range.contains(value) else { return "未知" }
            return String(Int(value.rounded())) + suffix
        }
        var summary: String {
            let preferred = bmsPackSocDsp.flatMap { (0...100).contains($0) ? $0 : nil }
            let power = display(preferred ?? bmsPackSoc, 0...100, "%")
            let range = display(imcuVehElecRng, 0...3000, " km")
            let inside = display(acInCarTemperature == -1 ? nil : acInCarTemperature, -60...100, "℃")
            let outside = display(outsideCarTemperature == -1 ? nil : outsideCarTemperature, -60...100, "℃")
            return "电量 \(power) · 续航 \(range)\n车内 \(inside) · 车外 \(outside)"
        }
    }
    struct Climate: Decodable {
        let acStatus: Int?
        init(from decoder: Decoder) throws {
            let flag: Int? = try VehicleFields(decoder).integer("acStatus")
            acStatus = flag.flatMap { (0...1).contains($0) ? $0 : nil }
        }
    }
    let period: Period?
    let ac: Climate?
    let isOnLine: Int?
    let isConnected: Int?
    let onLineTime: Int64?
    let offLineTime: Int64?
    let lock: Lock?
    let submission: Submission?
    let result: Outcome?

    var online: Bool? {
        if isOnLine == 1 { return true }
        if isOnLine == 0 { return false }
        if let offLineTime, let onLineTime, offLineTime > onLineTime { return false }
        guard let connected = isConnected, (0...1).contains(connected) else { return nil }
        return connected == 1
    }

    var receipt: String {
        guard let expected = submission?.eventId, !expected.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return result == nil ? "无回执" : "缺少提交记录，无法关联" }
        guard let result else { return "仅有提交记录，执行未知" }
        guard result.eventId == expected else { return "回执不匹配，已忽略" }
        guard let state = result.status?.controlResult?.state else { return "已匹配，缺执行结果" }
        return "已匹配，结果码 \(state)（含义待验证）"
    }

    func summary(now: Date) -> String {
        let link = online.map { $0 ? "在线" : "离线" } ?? "未知"
        let value = lock?.locked.map { $0 ? "已锁" : "未锁" } ?? "未知"
        var age = "锁状态时间未知"
        if let raw = lock?.eventTime, raw > 0 {
            let stamp = Double(raw) / (raw >= 1_000_000_000_000 ? 1000 : 1)
            let delta = now.timeIntervalSince1970 - stamp
            if delta >= 0 && delta < 315_576_000 {
                age = delta < 60 ? "不到 1 分钟前" : "\(Int(delta / 60)) 分钟前"
            }
        }
        let climate = ac?.acStatus.map { $0 == 0 ? "关闭" : "运行" } ?? "未知"
        let energy = period?.summary ?? "无能耗与温度数据"
        return "\(energy)\n历史空调 · \(climate)\n文件中的车辆网络 · \(link)\n历史车锁 · \(value) · \(age)\n\(receipt)\n实时车锁与把手状态未知"
    }

    var hasStatus: Bool {
        period?.hasReading == true || ac?.acStatus != nil || online != nil ||
            lock?.locked != nil || submission != nil || result != nil
    }

    enum ImportError: Error { case unsupported }
    static func read(_ data: Data) throws -> VehicleSnapshot {
        guard data.count <= 65536 else { throw ImportError.unsupported }
        let object = try JSONDecoder().decode(Self.self, from: data)
        guard object.hasStatus else { throw ImportError.unsupported }
        return object
    }
}

// Decode each field independently so a bad sibling cannot erase a useful reading.
struct VehicleFields {
    private struct Key: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }
        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { return nil }
    }
    private let fields: KeyedDecodingContainer<Key>

    init(_ decoder: Decoder) throws {
        fields = try decoder.container(keyedBy: Key.self)
    }

    func value<T: Decodable>(_ name: String) -> T? {
        try? fields.decode(T.self, forKey: Key(stringValue: name))
    }

    private func text(_ name: String) -> String? {
        let string: String? = value(name)
        return string?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func integer<T: FixedWidthInteger & Decodable>(_ name: String) -> T? {
        value(name) ?? text(name).flatMap { T($0) }
    }

    func number(_ name: String) -> Double? {
        guard let number: Double = value(name) ?? text(name).flatMap({ Double($0) }),
              number.isFinite else { return nil }
        return number
    }

    private struct Row<T: Decodable>: Decodable {
        let item: T?
        init(from decoder: Decoder) throws { item = try? T(from: decoder) }
    }

    func arrayCount(_ name: String) -> Int? {
        try? fields.nestedUnkeyedContainer(forKey: Key(stringValue: name)).count
    }

    func rows<T: Decodable>(_ name: String) -> [T]? {
        let rows: [Row<T>]? = value(name)
        return rows?.compactMap(\.item)
    }
}

extension VehicleSnapshot.Lock {
    init(from decoder: Decoder) throws {
        let fields = try VehicleFields(decoder)
        vehLockingState = fields.integer("vehLockingState")
        eventTime = fields.integer("eventTime")
    }
}

extension VehicleSnapshot.Period {
    init(from decoder: Decoder) throws {
        let fields = try VehicleFields(decoder)
        bmsPackSocDsp = fields.number("bmsPackSocDsp")
        bmsPackSoc = fields.number("bmsPackSoc")
        imcuVehElecRng = fields.number("imcuVehElecRng")
        acInCarTemperature = fields.number("acInCarTemperature")
        outsideCarTemperature = fields.number("outsideCarTemperature")
    }

    var hasReading: Bool {
        bmsPackSocDsp != nil || bmsPackSoc != nil || imcuVehElecRng != nil ||
            acInCarTemperature != nil || outsideCarTemperature != nil
    }
}

extension VehicleSnapshot {
    init(from decoder: Decoder) throws {
        let fields = try VehicleFields(decoder)
        period = fields.value("period")
        ac = fields.value("ac")
        isOnLine = fields.integer("isOnLine")
        isConnected = fields.integer("isConnected")
        onLineTime = fields.integer("onLineTime")
        offLineTime = fields.integer("offLineTime")
        lock = fields.value("lock")
        submission = fields.value("submission")
        result = fields.value("result")
    }
}
