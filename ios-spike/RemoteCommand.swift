import Foundation

/// 仅供离线核对。路径和数值见 docs/07，application 的所有键均待核实。
enum RemoteCommand: Equatable {
    enum Window: Int { case close = 1, open, vent }
    enum Seat: Int { case driver = 1, passenger = 2, rearLeft = 4, rearRight = 8 }
    enum Level: Int { case first = 1, second, third, off } // 仅确认 4 为关闭，前三档顺序待核实

    case acSwitch(Bool), acTarget(Int), lock, unlock, rearWindowHeat(Bool)
    case seatHeating(Level, Set<Seat>), seatVent(Level, Set<Seat>)
    case seek(start: Bool, seconds: Int), silentUnlockTrunk(Int), sunShade(Bool), window(Window)

    var commandType: String {
        switch self {
        case .acSwitch: return "acSwitch"
        case .acTarget: return "acTarget"
        case .lock, .unlock: return "lock"
        case .rearWindowHeat: return "acHtdRrWnd"
        case .seatHeating: return "seatHeating"
        case .seatVent: return "seatVent"
        case .seek: return "seek"
        case .silentUnlockTrunk: return "silentUnlck"
        case .sunShade: return "sunShade"
        case .window: return "window"
        }
    }

    struct Body: Encodable {
        let application: [String: Int]
        let clientId: String
        let needSendMsg: Int
        let timestamp: Int64
    }

    // timestamp 为 Unix 毫秒。座位暂按位掩码组合，仍需核实是否应传 ID 数组。
    func candidateBody(clientId: String, needSendMsg: Int, timestamp: Int64) -> Body? {
        guard validRemoteID(clientId), timestamp > 0 else { return nil }
        let fields: [String: Int]
        switch self {
        case .acSwitch(let on): fields = ["ACOnOffDspCmd": on ? 2 : 0]
        case .acTarget(let degrees): fields = ["rmtACTargetTemp": min(32, max(18, degrees))]
        // 锁与解锁的数值也没有证据，仅为区分两种离线样本。
        case .lock: fields = ["vehLockSwitchState": 1]
        case .unlock: fields = ["vehLockSwitchState": 0]
        case .rearWindowHeat(let on): fields = ["htdRrWndState": on ? 1 : 0]
        case .seatHeating(let level, let seats), .seatVent(let level, let seats):
            guard !seats.isEmpty else { return nil }
            fields = ["level": level.rawValue, "seats": seats.reduce(0) { $0 | $1.rawValue }]
        case .seek(let start, let seconds):
            guard seconds >= 0 else { return nil }
            fields = ["start": start ? 1 : 0, "durationSeconds": seconds]
        case .silentUnlockTrunk(let value): fields = ["ldspcSilentUnlckReq": min(15, max(1, value))]
        case .sunShade(let open): fields = ["sunshadeOpen": open ? 100 : 0]
        case .window(let action): fields = ["windowAction": action.rawValue]
        }
        return Body(application: fields, clientId: clientId, needSendMsg: needSendMsg, timestamp: timestamp)
    }
}

private func validRemoteID(_ value: String) -> Bool {
    !value.isEmpty && value.rangeOfCharacter(from: .whitespacesAndNewlines.union(.controlCharacters)) == nil
}

enum RemoteResponse {
    struct Receipt: Decodable {
        let eventId: String

        func resultQuery(clientId: String) -> [String: String]? {
            guard validRemoteID(clientId), validRemoteID(eventId) else { return nil }
            return ["clientId": clientId, "eventId": eventId]
        }
    }

    struct Result: Decodable {
        struct Status: Decodable {
            // docs/06 未给出 CState 的码表，保留原始对象，不推断执行成功。
            let controlResult: [String: Value]?
            let isOnline, constraint, sim: [String: Value]?
            let identify: String?
            let identifyCode: Int?
        }
        enum Value: Decodable {
            case string(String), integer(Int), flag(Bool)
            init(from decoder: Decoder) throws {
                let value = try decoder.singleValueContainer()
                if let s = try? value.decode(String.self) { self = .string(s) }
                else if let i = try? value.decode(Int.self) { self = .integer(i) }
                else { self = .flag(try value.decode(Bool.self)) }
            }
        }
        let eventId, clientId: String
        let channelId, application: String?
        let unionStates: [Int]?
        let status: Status
    }

    // 只提取响应内容，外层业务码未确认。缺失或损坏的数据不能用作车辆回读。
    private struct Envelope<T: Decodable>: Decodable {
        enum Key: String, CodingKey { case data }
        let data: T

        init(from decoder: Decoder) throws {
            let object = try decoder.container(keyedBy: Key.self)
            // 外层含 data 时禁止退回根节点，避免误读其他事件。
            data = try object.contains(.data) ? object.decode(T.self, forKey: .data) : T(from: decoder)
        }
    }

    private static func decode<T: Decodable>(_ bytes: Data) -> T? {
        try? JSONDecoder().decode(Envelope<T>.self, from: bytes).data
    }

    static func receipt(_ bytes: Data) -> Receipt? {
        guard let receipt: Receipt = decode(bytes), validRemoteID(receipt.eventId) else { return nil }
        return receipt
    }

    static func result(_ bytes: Data, clientId: String, eventId: String) -> Result? {
        guard validRemoteID(clientId), validRemoteID(eventId),
              let result: Result = decode(bytes), result.clientId == clientId,
              result.eventId == eventId, result.status.controlResult?.isEmpty == false else { return nil }
        return result
    }
}
