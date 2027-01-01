import Foundation
import Combine

/// 把现有无感引擎（`PresenceModel`）适配成新界面用的 `VehicleKeyBridge`。
/// 只读取已发布状态、只调用现有公开动作；不修改无感文件。正式根接线见 `docs/handoff/RK-CAR-001`。
@MainActor
final class PresenceVehicleKeyBridge: VehicleKeyBridge {
    private let model: PresenceModel
    var onStateChange: (@MainActor (VehicleKeyState) -> Void)?
    private var cancellables = Set<AnyCancellable>()

    init(model: PresenceModel? = nil) {
        let target = model ?? PresenceModel.shared
        self.model = target
        target.objectWillChange
            .sink { [weak self] _ in
                Task { @MainActor in
                    guard let self else { return }
                    self.onStateChange?(self.state)
                }
            }
            .store(in: &cancellables)
    }

    var state: VehicleKeyState {
        var s = VehicleKeyState()
        let loggedIn = model.stage == .ready
        if loggedIn && model.linkUp && model.authDone {
            s.bleState = .authenticated
        } else if loggedIn && model.connecting {
            s.bleState = .connecting
        } else if loggedIn && model.running {
            s.bleState = .scanning
        } else if loggedIn {
            s.bleState = .disconnected
        } else {
            s.bleState = .idle
        }
        s.connected = model.linkUp
        s.passiveArmed = model.passiveEnabled
        s.passiveActive = model.passiveEnabled && model.passiveHealthOK
        s.sensitivity = KeySensitivity(clamping: model.sensitivityLevel)
        s.keyStatus = (loggedIn && (model.hasKeyID || model.currentKeyReady)) ? .active : .unknown
        s.healthLabel = model.passiveEnabled ? model.passiveHealthLabel : nil
        s.healthIsWarning = model.passiveEnabled && !model.passiveHealthOK
        s.lastError = (model.passiveEnabled && !model.passiveHealthOK) ? model.passiveStatus : nil
        return s
    }

    func setPassiveArmed(_ enabled: Bool) async throws {
        model.setPassiveEnabled(enabled)
        onStateChange?(state)
    }

    func setSensitivity(_ level: KeySensitivity) async throws {
        model.setSensitivityLevel(level.rawValue)
        onStateChange?(state)
    }

    func rkeLock() async -> CarCommandReceipt { await performRKE(.lock, label: "上锁") }
    func rkeUnlock() async -> CarCommandReceipt { await performRKE(.unlock, label: "解锁") }
    func rkeOpenTrunk() async -> CarCommandReceipt { await performRKE(.trunkUnlock, label: "打开后备箱") }
    func rkeSeek(durationSec: Int) async -> CarCommandReceipt { await performRKE(.search, label: "寻车 \(durationSec) 秒") }

    func rkeStopSeek() async -> CarCommandReceipt {
        let now = Date()
        return CarCommandReceipt(id: "rke-\(UUID().uuidString)", commandType: "seek.stop", label: "停止寻车",
                                 channel: .ble, status: .failed, acceptedAt: now, completedAt: now,
                                 error: .commandRejected, detail: "蓝牙 RKE 没有独立的停止寻车动作")
    }

    /// 受控 RKE：沿用现有「每连接一次动作、失败/超时/断开后不重试」约束，仅观察 `rkeStatus/rkeBusy` 得出结果。
    private func performRKE(_ action: IccdCommands.RKEAction, label: String) async -> CarCommandReceipt {
        let now = Date()
        let id = "rke-\(UUID().uuidString)"
        guard model.canRKE else {
            return CarCommandReceipt(id: id, commandType: label, label: label, channel: .ble,
                                     status: .failed, acceptedAt: now, completedAt: now,
                                     error: .bleUnavailable, detail: "蓝牙钥匙未连接或尚未认证")
        }
        let before = model.rkeStatus
        model.sendRKE(action)
        var started = false
        for _ in 0..<6 {
            try? await Task.sleep(nanoseconds: 200_000_000)
            if model.rkeBusy || model.rkeStatus != before {
                started = true
                break
            }
        }
        guard started else {
            return CarCommandReceipt(id: id, commandType: label, label: label, channel: .ble,
                                     status: .failed, acceptedAt: now, completedAt: now,
                                     error: .commandRejected,
                                     detail: "RKE 暂不可发：已有在途请求或本轮已动作，需要断开重连后再试")
        }
        let deadline = Date().addingTimeInterval(9)
        while Date() < deadline {
            let status = model.rkeStatus
            if !model.rkeBusy {
                if status.contains("执行成功") {
                    return CarCommandReceipt(id: id, commandType: label, label: label, channel: .ble,
                                             status: .confirmed, acceptedAt: now, completedAt: Date(), error: nil,
                                             detail: "车端返回执行成功（00）；请以车灯/门锁实际动作为准")
                }
                if status.contains("返回失败") {
                    return CarCommandReceipt(id: id, commandType: label, label: label, channel: .ble,
                                             status: .failed, acceptedAt: now, completedAt: Date(),
                                             error: .commandRejected, detail: "车端返回失败；请以车灯/门锁实际动作为准")
                }
                if status.contains("超时") {
                    return CarCommandReceipt(id: id, commandType: label, label: label, channel: .ble,
                                             status: .timeout, acceptedAt: now, completedAt: Date(),
                                             error: .commandTimeout, detail: status)
                }
                if status.contains("失败") {
                    return CarCommandReceipt(id: id, commandType: label, label: label, channel: .ble,
                                             status: .failed, acceptedAt: now, completedAt: Date(),
                                             error: .commandRejected, detail: status)
                }
            }
            try? await Task.sleep(nanoseconds: 200_000_000)
        }
        return CarCommandReceipt(id: id, commandType: label, label: label, channel: .ble,
                                 status: .needsReview, acceptedAt: now, completedAt: Date(),
                                 error: .needsReview, detail: "等待车端结果超时，请现场核实后再操作")
    }
}

enum CarAccountError: LocalizedError {
    case useLegacyLogin

    var errorDescription: String? {
        "当前真实账号请在新版登录页完成短信登录。"
    }
}

/// 新版界面的真实账号适配：读取旧版 PresenceModel/SessionVault 已恢复的登录态。
/// 发码/登录由新版 UI 直接驱动 PresenceModel（含易盾），这里保留接口兼容。
@MainActor
final class PresenceAccountService: AccountServicing {
    private let model: PresenceModel

    init(model: PresenceModel? = nil) {
        self.model = model ?? PresenceModel.shared
    }

    var currentProfile: AccountProfile? {
        guard model.stage == .ready,
              let saved = SessionVault.load(),
              let tsp = saved["tspToken"], !tsp.isEmpty else { return nil }
        let phone = model.phone.trimmingCharacters(in: .whitespacesAndNewlines)
        let masked: String
        if phone.count == 11, phone.allSatisfy({ $0.isNumber }) {
            masked = String(phone.prefix(3)) + "****" + String(phone.suffix(4))
        } else {
            masked = "已登录"
        }
        return AccountProfile(name: "R7 车主", maskedPhone: masked,
                              devices: [AccountDevice(id: "this-device", name: "本机 iPhone", current: true, lastActiveText: "会话已恢复")])
    }

    func sendCode(phone: String) async throws {
        if currentProfile != nil { return }
        throw CarAccountError.useLegacyLogin
    }

    func login(phone: String, code: String) async throws -> AccountProfile {
        if let current = currentProfile { return current }
        throw CarAccountError.useLegacyLogin
    }

    func logout() async {
        model.cancelLogin()
    }
}
