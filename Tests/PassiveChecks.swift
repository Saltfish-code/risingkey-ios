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
check(PassivePolicy.shouldResetFailures(linkUp: true, eventFresh: true, stableSeconds: 60),
      "stable minute with fresh event resets failures")
check(!PassivePolicy.shouldResetFailures(linkUp: true, eventFresh: false, stableSeconds: 600),
      "stable minute with stale event does not reset failures (E30)")
check(!PassivePolicy.shouldResetFailures(linkUp: false, eventFresh: true, stableSeconds: 600),
      "disconnected with fresh flag still does not reset failures (E30)")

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

// 0.93（E27/E30）：常驻健康等级纯逻辑回归（不依赖 CoreBluetooth）。
func health(_ edit: (inout PassiveHealthInput) -> Void) -> PassiveHealthLevel {
    var i = PassiveHealthInput()
    i.passiveEnabled = true
    i.keyReady = true
    i.suffixSelected = true
    i.running = true
    i.loopAlive = true
    i.linkUp = true
    i.authOK = true
    i.rangingStarted = true
    i.eventFresh = true
    edit(&i)
    return PassiveHealthPolicy.level(i)
}
check(PassiveHealthPolicy.level(PassiveHealthInput()) == .off, "health off when passive disabled")
check(health { _ in } == .normal, "health normal when linked/auth/ranging and event fresh")
check(health { $0.eventFresh = false } == .abnormal, "E30: stale vehicle events show abnormal, not normal")
check(health { $0.bluetoothAvailable = false } == .unavailable, "E27: bluetooth off shows unavailable even when linked")
check(health { $0.keyReady = false } == .unavailable, "E27: missing key shows unavailable")
check(health { $0.suffixSelected = false } == .unavailable, "E27: missing vehicle suffix shows unavailable")
check(health { $0.loopAlive = false } == .unavailable, "E27: dead passive loop shows unavailable")
check(health { $0.running = false; $0.linkUp = false } == .recovering, "not running yet shows recovering")
check(health { $0.connecting = true; $0.linkUp = false; $0.authOK = false; $0.rangingStarted = false } == .recovering,
      "connecting shows recovering")
check(health { $0.reconnecting = true } == .recovering, "auto-rearm reconnect shows recovering")
check(health { $0.linkUp = false; $0.authOK = false; $0.rangingStarted = false; $0.eventFresh = false; $0.running = true } == .waiting,
      "linked down without failures shows waiting for vehicle")
check(health { $0.linkUp = false; $0.authOK = false; $0.rangingStarted = false; $0.eventFresh = false; $0.failures = 2 } == .recovering,
      "consecutive failures show recovering during backoff")
check(health { $0.linkUp = false; $0.authOK = false; $0.rangingStarted = false; $0.eventFresh = false; $0.fieldEnded = true } == .recovering,
      "ended round waiting backoff shows recovering")
check(health { $0.linkUp = false; $0.authOK = false; $0.rangingStarted = false; $0.eventFresh = false; $0.retryScheduled = true } == .recovering,
      "retry throttle shows recovering")
check(health { $0.linkUp = true; $0.authOK = false } == .recovering, "linked waiting auth shows recovering")
check(health { $0.linkUp = true; $0.rangingStarted = false } == .recovering, "linked waiting ranging shows recovering")
check(PassiveHealthLevel.normal.label == "正常" && PassiveHealthLevel.waiting.label == "等待车辆"
      && PassiveHealthLevel.recovering.label == "恢复中" && PassiveHealthLevel.abnormal.label == "状态异常"
      && PassiveHealthLevel.unavailable.label == "不可用" && PassiveHealthLevel.off.label == "未开启",
      "health labels match UI contract")

// 0.94：后台挂起期间失败后重挂挂起连接的限流窗口。
var rearmBudget = BackgroundRearmBudget(window: 60, limit: 4)
check(rearmBudget.allow(at: 100), "0.94: first background rearm allowed")
check(rearmBudget.allow(at: 101) && rearmBudget.allow(at: 102) && rearmBudget.allow(at: 103),
      "0.94: background rearm allowed up to limit")
check(rearmBudget.count == 4, "0.94: background rearm counts allowed attempts")
check(!rearmBudget.allow(at: 104), "0.94: background rearm rate limited after limit in window")
check(!rearmBudget.allow(at: 159.9), "0.94: background rearm still limited before window ends")
check(rearmBudget.allow(at: 160.1), "0.94: background rearm allowed after window resets")
check(rearmBudget.count == 1, "0.94: background rearm count resets with new window")
rearmBudget.reset()
check(rearmBudget.count == 0 && rearmBudget.allow(at: 161),
      "0.94: background rearm budget resets on foreground/ready")
var backwardsBudget = BackgroundRearmBudget(window: 60, limit: 1)
check(backwardsBudget.allow(at: 200) && !backwardsBudget.allow(at: 200.5),
      "0.94: single attempt limit holds within window")
check(backwardsBudget.allow(at: 199), "0.94: clock going backwards starts a fresh window")

// 0.95/0.97（E37/E41）：连接周期代号与迟到/重复回调隔离。
var attempt = LinkAttemptTracker()
check(!attempt.acceptsDisconnect, "0.95: initial attempt has no connect")
let generation1 = attempt.beginConnect()
check(!attempt.acceptsDisconnect(generation: generation1), "E37: stale disconnect before didConnect ignored")
attempt.markConnected(generation: generation1)
check(attempt.acceptsDisconnect(generation: generation1), "E37: disconnect after didConnect accepted")
let generation2 = attempt.beginConnect()
check(attempt.isCurrent(generation2) && !attempt.isCurrent(generation1), "E41: new attempt replaces old generation")
check(!attempt.acceptsDisconnect(generation: generation1), "E41: old task cancel callback ignored after new attempt starts")
attempt.markConnected(generation: generation1)
check(!attempt.acceptsDisconnect, "E41: late old didConnect cannot mark new attempt connected")
attempt.markConnected(generation: generation2)
check(attempt.acceptsDisconnect(generation: generation2), "E41: current generation accepts disconnect after didConnect")
check(!attempt.acceptsDisconnect(generation: generation1), "E41: duplicate old callback still ignored")
attempt.reset(generation: generation1)
check(attempt.isCurrent(generation2), "E41: stale reset cannot clear current attempt")
attempt.reset(generation: generation2)
check(!attempt.acceptsDisconnect, "E41: reset clears attempt ownership")
let generation3 = attempt.beginConnect()
attempt.markConnected(generation: generation3)
attempt.beginConnect()
check(!attempt.acceptsDisconnect, "E41: consecutive rebuild ignores prior connected state")
check(attempt.currentGeneration == generation3 + 1, "E41: generation advances across consecutive rebuilds")

print("PassiveChecks OK: \(checks) checks")
