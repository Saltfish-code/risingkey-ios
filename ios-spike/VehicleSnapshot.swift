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
            struct Value: Decodable { let state: Int? }
            let controlResult: Value?
        }
        let eventId: String
        let status: State?
    }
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
        return isConnected.map { $0 == 1 }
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
        return "文件中的车辆网络 · \(link)\n历史车锁 · \(value) · \(age)\n\(receipt)\n实时车锁与把手状态未知"
    }

    enum ImportError: Error { case unsupported }
    static func read(_ data: Data) throws -> VehicleSnapshot {
        guard data.count <= 65536 else { throw ImportError.unsupported }
        let object = try JSONDecoder().decode(Self.self, from: data)
        guard object.online != nil || object.lock?.vehLockingState != nil ||
                object.submission != nil || object.result != nil else { throw ImportError.unsupported }
        return object
    }
}
