import Foundation
#if canImport(Glibc)
import Glibc
#endif
#if canImport(Darwin)
import Darwin
#endif

// 0.86 常驻无感策略回归：不连接硬件或车辆。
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
check(PassivePolicy.backoffDelay(afterFailures: 3) == 30, "third failure waits 30s max")
check(PassivePolicy.backoffDelay(afterFailures: 9) == 30, "backoff caps at 30s")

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
check(!connect(3, sinceLast: 300), "third failure stops automatic retries")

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
check(!PassivePolicy.canRestartRound(passiveEnabled: true, running: true, ended: true, keyReady: true,
                                     failures: 3, secondsSinceLastAttempt: 300), "max failures stop restarts")
check(!PassivePolicy.canRestartRound(passiveEnabled: true, running: true, ended: false, keyReady: true,
                                     failures: 0, secondsSinceLastAttempt: nil), "active round is not restarted")

check(PassivePolicy.shouldResetFailures(linkUp: true, stableSeconds: 60), "stable minute resets failures")
check(!PassivePolicy.shouldResetFailures(linkUp: true, stableSeconds: 59), "less than a minute does not reset")
check(!PassivePolicy.shouldResetFailures(linkUp: false, stableSeconds: 600), "disconnected does not reset")

print("PassiveChecks OK: \(checks) checks")
