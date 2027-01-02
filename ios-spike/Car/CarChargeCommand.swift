import Foundation

/// 0.102 已实车确认的充电/放电云端指令：路径、application 字段与展示文案集中在一处。
/// 预约充电时间字段（startTime/endTime）按官方 4.3.2 实测为 4 位无冒号 HHmm（如 00:01→"0001"、08:00→"0800"）；
/// 只有 prepareStatus=1 时云端校验格式。放电截止编号 1..7 对应 20%..80%。
enum CarChargeCommand: Equatable {
    case start, stop, capOpen, capClose
    case limit80, limit90, limit100
    case current16A, currentMax
    case reserveOn, reserveOff
    case reserveOnAt(start: String, end: String)
    case reserveOffAt(start: String, end: String)
    case reserveSetAt(start: String, end: String)
    case dischargeStart, dischargeStop

    /// 预约时间归一化为云端要求的 HHmm（4 位无冒号）。
    /// 接受 "HH:mm" 或 "HHmm"；校验小时 0...23、分钟 0...59，非法输入原样返回。
    static func wireTime(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: ":", omittingEmptySubsequences: false)
        if parts.count == 2, let hour = Int(parts[0]), let minute = Int(parts[1]),
           (0...23).contains(hour), (0...59).contains(minute) {
            return String(format: "%02d%02d", hour, minute)
        }
        if parts.count == 1, trimmed.count == 4, trimmed.allSatisfy(\.isNumber),
           let hour = Int(trimmed.prefix(2)), let minute = Int(trimmed.suffix(2)),
           (0...23).contains(hour), (0...59).contains(minute) {
            return String(format: "%02d%02d", hour, minute)
        }
        return text
    }

    var path: String {
        switch self {
        case .start, .stop:
            return "car/charge/chrgng"
        case .capOpen, .capClose:
            return "car/charge/chargeCap"
        case .limit80, .limit90, .limit100:
            return "car/charge/onChargeEndElectric"
        case .current16A, .currentMax:
            return "car/charge/chargeElectricCurrent"
        case .reserveOn, .reserveOff, .reserveOnAt, .reserveOffAt, .reserveSetAt:
            return "car/charge/pepareChargeSetting"
        case .dischargeStart, .dischargeStop:
            return "car/charge/discharge"
        }
    }

    var application: [String: CarJSON] {
        switch self {
        case .start:
            return ["chargeStatus": .int(1)]
        case .stop:
            return ["chargeStatus": .int(2)]
        case .capOpen:
            return ["chargeCapStatus": .int(1)]
        case .capClose:
            return ["chargeCapStatus": .int(2)]
        case .limit80:
            return ["chargeEndElectric": .int(5)]
        case .limit90:
            return ["chargeEndElectric": .int(6)]
        case .limit100:
            return ["chargeEndElectric": .int(7)]
        case .current16A:
            return ["electricCurrent": .int(3)]
        case .currentMax:
            return ["electricCurrent": .int(4)]
        case .reserveOn:
            return ["startTime": .string("0000"), "endTime": .string("0759"),
                    "prepareStatus": .int(1), "isEndCharge": .int(0), "actionType": .int(1)]
        case .reserveOff:
            return ["startTime": .string("0000"), "endTime": .string("0759"),
                    "prepareStatus": .int(0), "isEndCharge": .int(0), "actionType": .int(1)]
        case .reserveOnAt(let start, let end):
            return ["startTime": .string(Self.wireTime(start)), "endTime": .string(Self.wireTime(end)),
                    "prepareStatus": .int(1), "isEndCharge": .int(0), "actionType": .int(1)]
        case .reserveOffAt(let start, let end):
            return ["startTime": .string(Self.wireTime(start)), "endTime": .string(Self.wireTime(end)),
                    "prepareStatus": .int(0), "isEndCharge": .int(0), "actionType": .int(1)]
        case .reserveSetAt(let start, let end):
            return ["startTime": .string(Self.wireTime(start)), "endTime": .string(Self.wireTime(end)),
                    "prepareStatus": .int(1), "isEndCharge": .int(0), "actionType": .int(2)]
        case .dischargeStart:
            return ["dischargeStatus": .int(1)]
        case .dischargeStop:
            return ["dischargeStatus": .int(2)]
        }
    }

    var label: String {
        switch self {
        case .start: return "开始充电"
        case .stop: return "停止充电"
        case .capOpen: return "打开充电口盖"
        case .capClose: return "关闭充电口盖"
        case .limit80: return "充电上限 80%"
        case .limit90: return "充电上限 90%"
        case .limit100: return "充电上限 100%"
        case .current16A: return "充电电流 16A"
        case .currentMax: return "充电电流 MAX"
        case .reserveOn: return "预约充电 00:00–07:59 开启"
        case .reserveOff: return "预约充电关闭"
        case .reserveOnAt(let start, let end): return "预约充电 \(start)–\(end) 开启"
        case .reserveOffAt: return "预约充电关闭"
        case .reserveSetAt(let start, let end): return "设置预约充电 \(start)–\(end)"
        case .dischargeStart: return "开始放电"
        case .dischargeStop: return "停止放电"
        }
    }

    /// 与指令一一对应的唯一合约键，用于回执/日志/确认档位。
    var contractType: String {
        switch self {
        case .start: return "charge.start"
        case .stop: return "charge.stop"
        case .capOpen: return "charge.capOpen"
        case .capClose: return "charge.capClose"
        case .limit80: return "charge.limit80"
        case .limit90: return "charge.limit90"
        case .limit100: return "charge.limit100"
        case .current16A: return "charge.current16A"
        case .currentMax: return "charge.currentMax"
        case .reserveOn: return "charge.reserveOn"
        case .reserveOff: return "charge.reserveOff"
        case .reserveOnAt: return "charge.reserveOnAt"
        case .reserveOffAt: return "charge.reserveOffAt"
        case .reserveSetAt: return "charge.reserveSetAt"
        case .dischargeStart: return "charge.dischargeStart"
        case .dischargeStop: return "charge.dischargeStop"
        }
    }
}
