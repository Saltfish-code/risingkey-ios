import Foundation

/// 数字钥匙蓝牙链路的对外状态。新界面只依赖这个结构，不直接读 `PresenceModel`。
/// 等无感 0.98 定版后，由适配器把 `PresenceModel` 的字段映射到这里（见 `docs/handoff/`）。
struct VehicleKeyState: Equatable {
    var bleState: BleLinkState = .idle
    var connected: Bool = false
    /// 用户打开了常驻无感。
    var passiveArmed: Bool = false
    /// 当前是否已进入可用的无感监听（与 `passiveArmed` 区分，健康度异常时为 false）。
    var passiveActive: Bool = false
    var sensitivity: KeySensitivity = .normal
    var lastAuthAt: Date?
    var keyStatus: CarKeyStatus = .unknown
    var validUntil: String?
    var keyIdMasked: String?
    /// 来自无感健康摘要的简短文字，例如「正常」「等待车辆」「恢复中」。
    var healthLabel: String?
    var healthIsWarning: Bool = false
    /// 最近一次失败原因，脱敏后的短句。
    var lastError: String?

    var canSendRKE: Bool {
        bleState == .authenticated && connected
    }
}

enum BleLinkState: String, Codable {
    case unsupported
    case idle
    case scanning
    case connecting
    case authenticated
    case disconnected
}

/// 新 UI 需要的钥匙 / 无感 / RKE 能力。实现方可以是 0.98 的适配器，也可以是预览替身。
@MainActor
protocol VehicleKeyBridge: AnyObject {
    var state: VehicleKeyState { get }
    var onStateChange: (@MainActor (VehicleKeyState) -> Void)? { get set }

    func setPassiveArmed(_ enabled: Bool) async throws
    func setSensitivity(_ level: KeySensitivity) async throws
    func rkeLock() async -> CarCommandReceipt
    func rkeUnlock() async -> CarCommandReceipt
    func rkeOpenTrunk() async -> CarCommandReceipt
    func rkeSeek(durationSec: Int) async -> CarCommandReceipt
    func rkeStopSeek() async -> CarCommandReceipt
}

/// 预览、离线测试与未接入 0.98 时使用的替身。不发任何蓝牙数据。
@MainActor
final class PreviewVehicleKeyBridge: VehicleKeyBridge {
    var state: VehicleKeyState {
        didSet { onStateChange?(state) }
    }
    var onStateChange: (@MainActor (VehicleKeyState) -> Void)?

    init(state: VehicleKeyState = VehicleKeyState()) {
        self.state = state
    }

    func setPassiveArmed(_ enabled: Bool) async throws {
        state.passiveArmed = enabled
        state.passiveActive = enabled && state.connected && state.keyStatus == .active
    }

    func setSensitivity(_ level: KeySensitivity) async throws {
        state.sensitivity = level
    }

    func rkeLock() async -> CarCommandReceipt { receipt(.lock(locked: true)) }
    func rkeUnlock() async -> CarCommandReceipt { receipt(.lock(locked: false)) }
    func rkeOpenTrunk() async -> CarCommandReceipt { receipt(.trunkOpen) }
    func rkeSeek(durationSec: Int) async -> CarCommandReceipt { receipt(.seek(start: true, seconds: durationSec)) }
    func rkeStopSeek() async -> CarCommandReceipt { receipt(.seek(start: false, seconds: 0)) }

    private func receipt(_ command: CarCommand) -> CarCommandReceipt {
        let now = Date()
        guard state.canSendRKE else {
            return CarCommandReceipt(id: "preview-\(UUID().uuidString)", commandType: command.contractType,
                                     label: command.label, channel: .ble, status: .failed, acceptedAt: now,
                                     completedAt: now, error: .bleUnavailable, detail: "预览替身未连接车辆")
        }
        return CarCommandReceipt(id: "preview-\(UUID().uuidString)", commandType: command.contractType,
                                 label: command.label, channel: .ble, status: .confirmed, acceptedAt: now,
                                 completedAt: now, error: nil, detail: "预览替身，未发送蓝牙")
    }
}
