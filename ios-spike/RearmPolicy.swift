import Foundation

/// 0.82：无感循环（自动重连）的纯 RSSI 趋势判定。
/// 只用于决定何时重新发起一次 ICCE 连接，不代表身份、位置许可或车辆锁状态。
/// 现场数据：每次新的 ICCE 连接/认证并启动 FFFD 测距广播后，车端约 2–3 秒无感解锁；
/// 同一连接内走远上锁后再走近不会再次解锁，因此检测到“持续走远 → 再持续走近”时由上层断开重连一次。
struct RearmPolicy {
    enum Event: Equatable {
        case away
        case approach
    }

    private let farThreshold: Int
    private let nearThreshold: Int
    private let farHold: TimeInterval
    private let nearHold: TimeInterval
    private let farResetDelta: Int
    private let nearResetDelta: Int
    private let gapReset: TimeInterval

    private(set) var away = false
    private var window: [Int] = []
    private var farSince: TimeInterval?
    private var nearSince: TimeInterval?
    private var previous: TimeInterval?

    init(farThreshold: Int = -80, nearThreshold: Int = -66, farHold: TimeInterval = 6,
         nearHold: TimeInterval = 1.5, farResetDelta: Int = 3, nearResetDelta: Int = 2,
         gapReset: TimeInterval = 4) {
        self.farThreshold = farThreshold
        self.nearThreshold = nearThreshold
        self.farHold = farHold
        self.nearHold = nearHold
        self.farResetDelta = farResetDelta
        self.nearResetDelta = nearResetDelta
        self.gapReset = gapReset
    }

    mutating func reset() {
        away = false
        window = []
        farSince = nil
        nearSince = nil
        previous = nil
    }

    /// 喂入一次车广播 RSSI；返回 `.away` 表示已确认持续走远，返回 `.approach` 表示走远后再次持续走近。
    /// 0.89：`farHoldOverride` 供行车保护临时延长走远确认时间；默认仍用初始化时的 farHold。
    mutating func observe(rssi: Int, at now: TimeInterval, farHoldOverride: TimeInterval? = nil) -> Event? {
        guard (-127...20).contains(rssi) else { return nil }
        if let previous {
            let gap = now - previous
            if gap < 0 || gap > gapReset {
                // 0.98（E57）：样本空窗后方向未知并清掉过期样本，不能把空窗当成仍在“走远”。
                window = []
                farSince = nil
                nearSince = nil
                away = false
            }
        }
        previous = now
        window.append(rssi)
        if window.count > 3 { window.removeFirst() }
        guard window.count == 3 else { return nil }
        let median = Double(window.sorted()[1])
        let effectiveFarHold = max(farHold, farHoldOverride ?? farHold)
        if !away {
            if median <= Double(farThreshold) {
                if farSince == nil { farSince = now }
                if let start = farSince, now - start >= effectiveFarHold {
                    away = true
                    window = []
                    nearSince = nil
                    return .away
                }
            } else {
                // 0.98（E61 S25）：中间带只作为候选，不累计持续走远时间；连续弱证据重新计时。
                farSince = nil
            }
            return nil
        }
        if median >= Double(nearThreshold) {
            if nearSince == nil { nearSince = now }
            if let start = nearSince, now - start >= nearHold {
                away = false
                window = []
                farSince = nil
                nearSince = nil
                return .approach
            }
        } else if median < Double(nearThreshold - nearResetDelta) {
            nearSince = nil
        }
        return nil
    }

    /// 车广播超过新鲜度窗口未再出现（视作已走远）时调用；已经处于走远状态时不重复触发。
    mutating func forceAway() -> Event? {
        guard !away else { return nil }
        away = true
        window = []
        farSince = nil
        nearSince = nil
        previous = nil
        return .away
    }
}

/// 0.98: 解锁后未开门、车端约 30–35 秒超时回锁且手机仍在车旁时的近处重建判定。
enum TimeoutRelockPolicy {
    static let minUnlockAge: TimeInterval = 25
    static let maxUnlockAge: TimeInterval = 50
    static let lockNotifyQuietWindow: TimeInterval = 8

    static func shouldRearmNear(unlockedAt: TimeInterval?, now: TimeInterval,
                                sawCarInUse: Bool, lastLockNotifyAt: TimeInterval?,
                                carInUseGuard: Bool) -> Bool {
        guard !sawCarInUse, !carInUseGuard, let unlockedAt else { return false }
        let age = now - unlockedAt
        guard age >= minUnlockAge, age <= maxUnlockAge else { return false }
        if let lastLockNotifyAt {
            let sinceNotify = now - lastLockNotifyAt
            if sinceNotify >= 0, sinceNotify <= lockNotifyQuietWindow { return false }
        }
        return true
    }
}

/// 0.98：超时回锁后恢复判定。时间窗只用于判定“可能是超时回锁”的候选；
/// 真正触发重连必须先看到离开证据，再看到接近证据。静止近场不触发；锁通知晚到可取消。
struct TimeoutRelockRecoveryPolicy {
    private let farThreshold: Int
    private let nearThreshold: Int
    private let farHold: TimeInterval
    private let nearHold: TimeInterval
    private let gapReset: TimeInterval

    private(set) var isArmed = false
    private var left = false
    private var leftSince: TimeInterval?
    private var nearSince: TimeInterval?
    private var previous: TimeInterval?
    private var window: [Int] = []

    init(farThreshold: Int = -80, nearThreshold: Int = -70,
         farHold: TimeInterval = 3.0, nearHold: TimeInterval = 1.5,
         gapReset: TimeInterval = 6.0) {
        self.farThreshold = farThreshold
        self.nearThreshold = nearThreshold
        self.farHold = farHold
        self.nearHold = nearHold
        self.gapReset = gapReset
    }

    mutating func arm() {
        isArmed = true
        left = false
        leftSince = nil
        nearSince = nil
        previous = nil
        window = []
    }

    mutating func cancel() {
        isArmed = false
        left = false
        leftSince = nil
        nearSince = nil
        previous = nil
        window = []
    }

    /// 喂入一次车广播 RSSI；只有“离开证据 -> 再接近证据”完整成立才返回 true，且仅触发一次。
    mutating func observe(rssi: Int, at now: TimeInterval) -> Bool {
        guard isArmed, (-127...20).contains(rssi), now.isFinite else { return false }
        if let previous {
            let gap = now - previous
            if gap < 0 || gap > gapReset {
                // 样本空窗后方向未知：清空证据但保持 armed，必须重新积累离开/接近证据。
                window = []
                leftSince = nil
                nearSince = nil
                left = false
            }
        }
        previous = now
        window.append(rssi)
        if window.count > 3 { window.removeFirst() }
        guard window.count == 3 else { return false }
        let median = window.sorted()[1]

        if !left {
            if median <= farThreshold {
                if leftSince == nil { leftSince = now }
                if let start = leftSince, now - start >= farHold {
                    left = true
                    leftSince = nil
                    nearSince = nil
                    window = [] // 需要 3 个新样本重新判断接近
                }
            } else {
                leftSince = nil
            }
            return false
        }

        if median >= nearThreshold {
            if nearSince == nil { nearSince = now }
            if let start = nearSince, now - start >= nearHold {
                isArmed = false
                left = false
                nearSince = nil
                window = []
                previous = nil
                return true
            }
        } else if median < nearThreshold - 2 {
            nearSince = nil
        }
        return false
    }
}
