import Foundation
#if canImport(Glibc)
import Glibc
#endif
#if canImport(Darwin)
import Darwin
#endif

// 0.86 常驻无感策略回归：不连接硬件或车辆。
// 0.91：连续失败不再永久停用；改为封顶退避 + 前台清零；新增锁车走远提前重建策略的纯逻辑回归。
var checks = 0
func check(_ ok: Bool, _ message: String) {
    checks += 1
    if !ok {
        print("PASSIVE CHECK FAILED: \(message)")
        exit(1)
    }
}

check(PassivePolicy.canStart(keyReady: true, suffixConfirmed: true, sessionReady: true), "ready to start")
check(!PassivePolicy.canStart(keyReady: false, suffixConfirmed: true, sessionReady: true), "key required")
check(!PassivePolicy.canStart(keyReady: true, suffixConfirmed: false, sessionReady: true), "suffix required")
check(!PassivePolicy.canStart(keyReady: true, suffixConfirmed: true, sessionReady: false), "session required")

check(PassivePolicy.backoffDelay(afterFailures: 0) == 0, "no wait before first attempt")
check(PassivePolicy.backoffDelay(afterFailures: 1) == 5, "first failure waits 5s")
check(PassivePolicy.backoffDelay(afterFailures: 2) == 15, "second failure waits 15s")
check(PassivePolicy.backoffDelay(afterFailures: 3) == 30, "third failure waits 30s")
check(PassivePolicy.backoffDelay(afterFailures: 4) == 60, "fourth failure waits 60s")
check(PassivePolicy.backoffDelay(afterFailures: 9) == 60, "backoff caps at 60s and never stops")
check(PassivePolicy.longBackoffThreshold == 3, "three failures is only the long-backoff threshold")

func connect(_ failures: Int, sinceLast: TimeInterval? = nil, ended: Bool = false,
             targetFresh: Bool = true, linkUp: Bool = false, connecting: Bool = false,
             keyReady: Bool = true, enabled: Bool = true) -> Bool {
    PassivePolicy.shouldConnect(passiveEnabled: enabled, running: true, ended: ended, linkUp: linkUp,
                                connecting: connecting, keyReady: keyReady, targetFresh: targetFresh,
                                lastSeenAge: 0.5, failures: failures, secondsSinceLastAttempt: sinceLast)
}

check(connect(0), "connected target can connect")
check(!connect(0, targetFresh: false), "stale target blocks connect")
check(!connect(0, ended: true), "ended round blocks connect")
check(!connect(0, linkUp: true), "already linked blocks connect")
check(!connect(0, connecting: true), "in-flight connect blocks connect")
check(!connect(0, keyReady: false), "missing key blocks connect")
check(!connect(0, enabled: false), "passive off blocks connect")
check(connect(1, sinceLast: 5), "retry allowed after 5s")
check(!connect(1, sinceLast: 4.9), "retry blocked before 5s")
check(connect(2, sinceLast: 15), "retry allowed after 15s")
check(!connect(2, sinceLast: 14.9), "retry blocked before 15s")
check(connect(3, sinceLast: 30), "third failure still retries after 30s")
check(!connect(3, sinceLast: 29.9), "third failure waits for 30s backoff")
check(connect(4, sinceLast: 60), "fourth failure still retries after 60s")
check(!connect(9, sinceLast: 59.9), "long backoff is capped at 60s")
check(connect(9, sinceLast: 60), "long backoff never permanently stops")

check(!PassivePolicy.shouldConnect(passiveEnabled: true, running: true, ended: false, linkUp: false,
                                   connecting: false, keyReady: true, targetFresh: true,
                                   lastSeenAge: 2.1, failures: 0, secondsSinceLastAttempt: nil),
      "lastSeen older than 2s blocks connect")
check(PassivePolicy.shouldConnect(passiveEnabled: true, running: true, ended: false, linkUp: false,
                                  connecting: false, keyReady: true, targetFresh: true,
                                  lastSeenAge: 0.5, failures: 0, secondsSinceLastAttempt: nil),
      "fresh target with no prior attempt allowed")

check(PassivePolicy.canRestartRound(passiveEnabled: true, running: true, ended: true, keyReady: true,
                                    failures: 1, secondsSinceLastAttempt: 5), "failed round restarts after 5s")
check(!PassivePolicy.canRestartRound(passiveEnabled: true, running: true, ended: true, keyReady: true,
                                     failures: 1, secondsSinceLastAttempt: 4.9), "failed round waits 5s")
check(PassivePolicy.canRestartRound(passiveEnabled: true, running: true, ended: true, keyReady: true,
                                    failures: 3, secondsSinceLastAttempt: 30), "third failure round restarts after 30s")
check(!PassivePolicy.canRestartRound(passiveEnabled: true, running: true, ended: true, keyReady: true,
                                     failures: 3, secondsSinceLastAttempt: 29.9), "third failure waits 30s before restart")
check(PassivePolicy.canRestartRound(passiveEnabled: true, running: true, ended: true, keyReady: true,
                                    failures: 4, secondsSinceLastAttempt: 60), "fourth failure round restarts after 60s")
check(PassivePolicy.canRestartRound(passiveEnabled: true, running: true, ended: true, keyReady: true,
                                    failures: 9, secondsSinceLastAttempt: 60), "long backoff still restarts rounds")
check(!PassivePolicy.canRestartRound(passiveEnabled: true, running: true, ended: false, keyReady: true,
                                     failures: 0, secondsSinceLastAttempt: nil), "active round is not restarted")

check(PassivePolicy.shouldResetFailures(linkUp: true, stableSeconds: 60), "stable minute resets failures")
check(!PassivePolicy.shouldResetFailures(linkUp: true, stableSeconds: 59), "less than a minute does not reset")
check(!PassivePolicy.shouldResetFailures(linkUp: false, stableSeconds: 600), "disconnected does not reset")

// 0.91：锁车走远提前重建策略（连续 ≤ -86 dBm 满 3 秒触发一次）。
var away = AwayRebuildPolicy()
check(!away.observe(rssi: -80, at: 0), "near sample does not arm rebuild")
check(!away.observe(rssi: -80, at: 5), "near sample holds no far start")
check(!away.observe(rssi: -80, at: 10), "near samples never trigger rebuild")
away.reset()
check(!away.observe(rssi: -86, at: 0), "first far sample starts hold")
check(!away.observe(rssi: -88, at: 2), "second far sample before 3s hold")
check(away.observe(rssi: -87, at: 4), "far samples >= 3s trigger once")
check(!away.observe(rssi: -90, at: 6), "rebuild fires only once until reset")
away.reset()
check(!away.observe(rssi: -90, at: 0), "far sample starts new hold")
check(!away.observe(rssi: -70, at: 2), "returning near resets far hold")
check(!away.observe(rssi: -90, at: 4), "new far hold after return")
check(!away.observe(rssi: -90, at: 6), "new far hold not yet 3s")
check(away.observe(rssi: -90, at: 7), "new far hold triggers after 3s")
away.reset()
check(!away.observe(rssi: -90, at: 0), "far sample before gap")
check(!away.observe(rssi: -90, at: 10), "gap > 6s resets far hold")
check(!away.observe(rssi: -90, at: 12), "resumed far hold after gap is 2s")
check(away.observe(rssi: -90, at: 14), "resumed far hold triggers after 3s")
away.reset()
check(!away.observe(rssi: -90, at: 0), "far sample before hysteresis")
check(!away.observe(rssi: -81, at: 2), "sample above hysteresis resets hold")
check(!away.observe(rssi: -90, at: 4), "hold restarts after hysteresis reset")
check(away.observe(rssi: -90, at: 8), "hold triggers after restart")
away.reset()
check(!away.observe(rssi: -128, at: 0), "out-of-range low RSSI ignored")
check(!away.observe(rssi: 21, at: 0), "out-of-range high RSSI ignored")
check(!away.observe(rssi: -90, at: 2), "valid far sample starts hold after invalid")
check(!away.observe(rssi: -90, at: 4), "hold not yet 3s after invalid")
check(away.observe(rssi: -90, at: 6), "hold triggers 3s after first valid far sample")
away.reset()
check(!away.observe(rssi: -86, at: 0), "exact threshold starts hold")
check(!away.observe(rssi: -86, at: 1), "exact threshold 1s")
check(!away.observe(rssi: -86, at: 2.9), "exact threshold just before 3s")
check(away.observe(rssi: -86, at: 3), "exact threshold triggers at 3s")

print("PassiveChecks OK: \(checks) checks")
