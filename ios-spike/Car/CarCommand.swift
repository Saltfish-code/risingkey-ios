import Foundation

/// 界面动作与接口契约（`API-CONTRACT.md` 第 3 节）对齐的领域指令。
/// 这里只负责语义和校验；到云端 command_type 与 `application` 的映射在 `CloudCommandTable`。
enum CarCommand: Equatable {
    case lock(locked: Bool)
    case climatePower(on: Bool)
    case climateTarget(celsius: Double)
    case frontDefrost(on: Bool)
    case rearDefrost(on: Bool)
    case seatHeat(seat: CarSeat, level: Int)
    case seatVent(seat: CarSeat, level: Int)
    case windows(action: CarWindowAction, targets: Set<CarWindow>)
    case trunkOpen
    case seek(start: Bool, seconds: Int)
    case sunShade(open: Bool)

    /// `API-CONTRACT.md` 里的前端动作类型。
    var contractType: String {
        switch self {
        case .lock: return "lock"
        case .climatePower: return "climate.setPower"
        case .climateTarget: return "climate.setTemperature"
        case .frontDefrost: return "climate.setFrontDefrost"
        case .rearDefrost: return "climate.setRearDefrost"
        case .seatHeat: return "seat.setHeat"
        case .seatVent: return "seat.setVent"
        case .windows: return "windows.set"
        case .trunkOpen: return "trunk.open"
        case .seek(let start, _): return start ? "seek.start" : "seek.stop"
        case .sunShade: return "sunShade.set"
        }
    }

    /// 非法输入返回 nil；调用方必须在提交前检查。
    func validated() -> CarCommand? {
        switch self {
        case .lock, .climatePower, .rearDefrost, .trunkOpen, .sunShade, .frontDefrost:
            return self
        case .climateTarget(let celsius):
            guard celsius.isFinite, celsius >= 18, celsius <= 32,
                  (celsius * 2).rounded() == celsius * 2 else { return nil }
            return self
        case .seatHeat(_, let level), .seatVent(_, let level):
            guard (0...3).contains(level) else { return nil }
            return self
        case .windows(_, let targets):
            return targets == Set(CarWindow.allCases) ? self : nil
        case .seek(let start, let seconds):
            guard seconds >= 0, seconds <= 60 else { return nil }
            return start ? (seconds > 0 ? self : nil) : self
        }
    }

    /// 操作记录与回执面板用的中文标签。
    var label: String {
        switch self {
        case .lock(let locked): return locked ? "上锁" : "解锁"
        case .climatePower(let on): return on ? "空调开启" : "空调关闭"
        case .climateTarget(let celsius): return String(format: "空调温度 %.1f°C", celsius)
        case .frontDefrost(let on): return on ? "前风挡除雾开启" : "前风挡除雾关闭"
        case .rearDefrost(let on): return on ? "后窗除雾开启" : "后窗除雾关闭"
        case .seatHeat(let seat, let level):
            return level == 0 ? "\(seat.label)座椅加热关闭" : "\(seat.label)座椅加热 \(level) 档"
        case .seatVent(let seat, let level):
            return level == 0 ? "\(seat.label)座椅通风关闭" : "\(seat.label)座椅通风 \(level) 档"
        case .windows(let action, _): return "车窗\(action.label)"
        case .trunkOpen: return "打开后备箱"
        case .seek(let start, let seconds): return start ? "寻车 \(seconds) 秒" : "停止寻车"
        case .sunShade(let open): return open ? "遮阳帘打开" : "遮阳帘关闭"
        }
    }

    /// 解锁、后备箱和寻车属于高风险或会移动车辆部件的动作，界面必须额外确认。
    var requiresConfirmation: Bool {
        switch self {
        case .lock(let locked): return !locked
        case .trunkOpen: return true
        case .seek(let start, _): return start
        default: return false
        }
    }
}

/// 座椅位置，数值是已确认的位掩码（`docs/07`）。
enum CarSeat: Int, CaseIterable, Codable {
    case driver = 1
    case passenger = 2
    case rearLeft = 4
    case rearRight = 8

    var label: String {
        switch self {
        case .driver: return "主驾"
        case .passenger: return "副驾"
        case .rearLeft: return "左后"
        case .rearRight: return "右后"
        }
    }
}

/// 车窗动作，数值沿用 `WindowAction` 的 close=1/open=2/vent=3。
enum CarWindowAction: Int, Codable {
    case close = 1
    case open = 2
    case vent = 3

    var label: String {
        switch self {
        case .close: return "全关"
        case .open: return "全开"
        case .vent: return "透气"
        }
    }
}

enum CarCommandChannel: String, Codable {
    case cloud
    case ble
}

enum CarCommandStatus: String, Codable {
    case pending
    case confirmed
    case failed
    case timeout
    case needsReview
}

struct CarCommandError: Codable, Equatable {
    let code: String
    let message: String
    let retryable: Bool

    static let vehicleOffline = CarCommandError(code: "VEHICLE_OFFLINE", message: "车辆离线", retryable: true)
    static let bleUnavailable = CarCommandError(code: "BLE_UNAVAILABLE", message: "蓝牙钥匙未连接", retryable: true)
    static let keyNotActive = CarCommandError(code: "KEY_NOT_ACTIVE", message: "数字钥匙未激活", retryable: false)
    static let commandRejected = CarCommandError(code: "COMMAND_REJECTED", message: "车辆未接受该指令", retryable: false)
    static let commandTimeout = CarCommandError(code: "COMMAND_TIMEOUT", message: "等待车辆回执超时，结果未确认", retryable: true)
    static let rateLimited = CarCommandError(code: "RATE_LIMITED", message: "操作太频繁，请稍后再试", retryable: true)
    static let authExpired = CarCommandError(code: "AUTH_EXPIRED", message: "登录已过期，请重新登录", retryable: false)
    static let unknown = CarCommandError(code: "UNKNOWN", message: "指令失败，请稍后重试", retryable: true)
    static let needsReview = CarCommandError(code: "NEEDS_REVIEW", message: "车辆回执未确认，请现场核实后再操作", retryable: false)
    static let unverified = CarCommandError(code: "COMMAND_UNVERIFIED", message: "该指令的云端字段尚未验证", retryable: false)

    var isRetryable: Bool { retryable }
}

/// 车控入口的明确受理结果：未接收时给出可展示的原因，调用方据此回滚草稿/提示。
enum CarCommandAdmission: Equatable {
    case accepted
    case rejected(String)

    var isAccepted: Bool {
        if case .accepted = self { return true }
        return false
    }

    var rejectionReason: String? {
        if case .rejected(let reason) = self { return reason }
        return nil
    }
}

struct CarCommandReceipt: Codable, Equatable, Identifiable {
    let id: String
    var commandType: String
    var label: String
    var channel: CarCommandChannel
    var status: CarCommandStatus
    var acceptedAt: Date
    var completedAt: Date?
    var error: CarCommandError?
    var detail: String?

    var isTerminal: Bool { status != .pending }
}
