import Foundation

/// 0.86 常驻无感策略（纯逻辑，离线可测）。
/// 0.91：连续失败不再永久停用常驻；改为 5/15/30/60 秒封顶退避，回到前台、蓝牙恢复或命中车辆广播时清零并立即重试。
struct PassivePolicy {
    /// 达到该失败次数后进入 60 秒长退避；只是降速，不停止常驻。
    static let longBackoffThreshold = 3
    static let backoff: [TimeInterval] = [5, 15, 30, 60]
    static let stableResetSeconds: TimeInterval = 60

    static func canStart(keyReady: Bool, suffixConfirmed: Bool, sessionReady: Bool) -> Bool {
        keyReady && suffixConfirmed && sessionReady
    }

    static func backoffDelay(afterFailures failures: Int) -> TimeInterval {
        guard failures > 0 else { return 0 }
        let index = min(failures - 1, backoff.count - 1)
        return backoff[index]
    }

    /// 上一轮仍在扫描/等待目标时：是否允许发起下一次自动连接。
    static func shouldConnect(passiveEnabled: Bool, running: Bool, ended: Bool, linkUp: Bool,
                              connecting: Bool, keyReady: Bool, targetFresh: Bool,
                              lastSeenAge: TimeInterval, failures: Int,
                              secondsSinceLastAttempt: TimeInterval?) -> Bool {
        guard passiveEnabled, running, !ended, !linkUp, !connecting, keyReady, targetFresh else { return false }
        guard lastSeenAge <= 2.0 else { return false }
        if let secondsSinceLastAttempt, secondsSinceLastAttempt < backoffDelay(afterFailures: failures) {
            return false
        }
        return true
    }

    /// 失败/断开导致本轮已结束后：是否允许重建扫描轮再试。达到长退避阈值后按封顶间隔继续重试。
    static func canRestartRound(passiveEnabled: Bool, running: Bool, ended: Bool, keyReady: Bool,
                                failures: Int, secondsSinceLastAttempt: TimeInterval?) -> Bool {
        guard passiveEnabled, running, ended, keyReady else { return false }
        if let secondsSinceLastAttempt {
            return secondsSinceLastAttempt >= backoffDelay(afterFailures: failures)
        }
        return true
    }

    static func shouldResetFailures(linkUp: Bool, eventFresh: Bool = true,
                                    stableSeconds: TimeInterval) -> Bool {
        linkUp && eventFresh && stableSeconds >= stableResetSeconds
    }
}

/// 0.93：首页/引导页共用的常驻健康等级，避免“循环在跑就显示绿勾”的假健康。
enum PassiveHealthLevel: String, Equatable {
    case off
    case normal
    case waiting
    case recovering
    case abnormal
    case unavailable

    var label: String {
        switch self {
        case .off: return "未开启"
        case .normal: return "正常"
        case .waiting: return "等待车辆"
        case .recovering: return "恢复中"
        case .abnormal: return "状态异常"
        case .unavailable: return "不可用"
        }
    }
}

struct PassiveHealthInput: Equatable {
    var passiveEnabled = false
    var keyReady = false
    var suffixSelected = false
    var running = false
    var loopAlive = false
    var bluetoothAvailable = true
    var connecting = false
    var reconnecting = false
    var linkUp = false
    var authOK = false
    var rangingStarted = false
    var eventFresh = false
    var fieldEnded = false
    var failures = 0
    var retryScheduled = false
}

enum PassiveHealthPolicy {
    static func level(_ i: PassiveHealthInput) -> PassiveHealthLevel {
        guard i.passiveEnabled else { return .off }
        guard i.keyReady, i.suffixSelected, i.loopAlive else { return .unavailable }
        if !i.bluetoothAvailable { return .unavailable }
        if i.reconnecting || i.connecting { return .recovering }
        if i.linkUp {
            guard i.authOK, i.rangingStarted else { return .recovering }
            return i.eventFresh ? .normal : .abnormal
        }
        if !i.running || i.fieldEnded || i.failures > 0 || i.retryScheduled { return .recovering }
        return .waiting
    }
}

/// 0.91：车端已上锁后，等手机真正走远（默认连续 ≤ -86 dBm 满 3 秒）再触发一次提前重连。
/// 新连接在远处建立后，车端仍会在人靠近时自行解锁（原厂同连接逻辑），避免等到走到车边才重连的 4–5 秒等待。
struct AwayRebuildPolicy {
    private let farThreshold: Int
    private let farHold: TimeInterval
    private let resetDelta: Int
    private let gapReset: TimeInterval
    private var farSince: TimeInterval?
    private var previous: TimeInterval?
    private var fired = false

    init(farThreshold: Int = -86, farHold: TimeInterval = 3.0,
         resetDelta: Int = 4, gapReset: TimeInterval = 6.0) {
        self.farThreshold = farThreshold
        self.farHold = farHold
        self.resetDelta = resetDelta
        self.gapReset = gapReset
    }

    mutating func reset() {
        farSince = nil
        previous = nil
        fired = false
    }

    /// 返回 true 表示本次采样满足走远重建条件；每次 reset 后最多触发一次。
    mutating func observe(rssi: Int, at now: TimeInterval) -> Bool {
        guard (-127...20).contains(rssi), !fired else { return false }
        if let previous, now < previous || now - previous > gapReset {
            farSince = nil
        }
        previous = now
        if rssi <= farThreshold {
            if farSince == nil { farSince = now }
            if let start = farSince, now - start >= farHold {
                fired = true
                farSince = nil
                return true
            }
        } else if rssi > farThreshold + resetDelta {
            farSince = nil
        }
        return false
    }
}

/// 0.94：后台挂起期间失败后重挂挂起连接的限流窗口（纯逻辑，离线可测）。
/// iOS 挂起后 App 内的 0.4 秒循环/退避计时不会继续跑；后台每次失败都由系统回调唤醒时，
/// 在窗口内允许重开一轮并重新 `connect(peripheralID:)`，次数用完就等下一次蓝牙事件或回前台，避免快速失败打转。
struct BackgroundRearmBudget {
    let window: TimeInterval
    let limit: Int
    private var windowStart: TimeInterval?
    private(set) var count = 0

    init(window: TimeInterval = 60, limit: Int = 4) {
        self.window = window
        self.limit = limit
    }

    mutating func reset() {
        windowStart = nil
        count = 0
    }

    /// 允许时记一次并返回 true；窗口内达到上限返回 false。
    mutating func allow(at now: TimeInterval) -> Bool {
        if let start = windowStart, now >= start, now - start < window {
            guard count < limit else { return false }
        } else {
            windowStart = now
            count = 0
        }
        count += 1
        return true
    }
}

/// 0.97（E37/E41）：连接尝试归属判断（纯逻辑，离线可测）。
/// 每次连接尝试有独立代号；回调只有命中当前代号且当前尝试已 didConnect 才被接受，
/// 避免旧连接取消回调、迟到 didConnect、重复回调或旧 reset 修改新连接状态。
struct LinkAttemptTracker: Equatable {
    private(set) var generation: UInt64 = 0
    private(set) var activeGeneration: UInt64?
    private(set) var connectedGeneration: UInt64?

    var currentGeneration: UInt64? { activeGeneration }

    @discardableResult
    mutating func beginConnect() -> UInt64 {
        generation &+= 1
        activeGeneration = generation
        connectedGeneration = nil
        return generation
    }

    mutating func markConnected() {
        guard let active = activeGeneration else { return }
        connectedGeneration = active
    }

    mutating func markConnected(generation: UInt64) {
        guard activeGeneration == generation else { return }
        connectedGeneration = generation
    }

    mutating func reset() {
        activeGeneration = nil
        connectedGeneration = nil
    }

    mutating func reset(generation: UInt64) {
        guard activeGeneration == generation else { return }
        activeGeneration = nil
        connectedGeneration = nil
    }

    mutating func complete(generation: UInt64, acceptDisconnect: Bool) -> Bool {
        guard acceptsDisconnect(generation: generation) else { return false }
        if acceptDisconnect {
            activeGeneration = nil
            connectedGeneration = nil
            return true
        }
        return false
    }

    var acceptsDisconnect: Bool {
        guard let active = activeGeneration else { return false }
        return connectedGeneration == active
    }

    func acceptsDisconnect(generation: UInt64) -> Bool {
        activeGeneration == generation && connectedGeneration == generation
    }

    func isCurrent(_ generation: UInt64) -> Bool {
        activeGeneration == generation
    }
}
