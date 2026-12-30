import Foundation

/// 0.86 常驻无感策略（纯逻辑，离线可测）：只在用户明确开启后自动扫描/连接；
/// 连续失败达到上限后暂停，等待用户手动重开，避免无限重连。
struct PassivePolicy {
    static let maxConsecutiveFailures = 3
    static let backoff: [TimeInterval] = [5, 15, 30]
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
        guard lastSeenAge <= 2.0, failures < maxConsecutiveFailures else { return false }
        if let secondsSinceLastAttempt, secondsSinceLastAttempt < backoffDelay(afterFailures: failures) {
            return false
        }
        return true
    }

    /// 失败/断开导致本轮已结束后：是否允许重建扫描轮再试。
    static func canRestartRound(passiveEnabled: Bool, running: Bool, ended: Bool, keyReady: Bool,
                                failures: Int, secondsSinceLastAttempt: TimeInterval?) -> Bool {
        guard passiveEnabled, running, ended, keyReady, failures < maxConsecutiveFailures else { return false }
        if let secondsSinceLastAttempt {
            return secondsSinceLastAttempt >= backoffDelay(afterFailures: failures)
        }
        return true
    }

    static func shouldResetFailures(linkUp: Bool, stableSeconds: TimeInterval) -> Bool {
        linkUp && stableSeconds >= stableResetSeconds
    }
}
