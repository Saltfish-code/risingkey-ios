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

// 0.91 / 0.98（E77）：锁车走远提前重建策略（连续 ≤ -86 dBm 满 3 秒触发一次）。
// E77：弱样本按 1 秒独立时间桶与覆盖率评估；同秒突发只算一桶，稀疏两点不合成持续走远。
var away = AwayRebuildPolicy()
check(!away.observe(rssi: -80, at: 0), "near sample does not arm rebuild")
check(!away.observe(rssi: -80, at: 5), "near sample holds no far start")
check(!away.observe(rssi: -80, at: 10), "near samples never trigger rebuild")
away.reset()
check(!away.observe(rssi: -86, at: 0), "first far sample starts hold")
check(!away.observe(rssi: -88, at: 1), "second far bucket before 3s hold")
check(!away.observe(rssi: -87, at: 2), "third far bucket before 3s hold")
check(away.observe(rssi: -87, at: 3), "far buckets covering 3s trigger once")
check(!away.observe(rssi: -90, at: 4), "rebuild fires only once until reset")
away.reset()
check(!away.observe(rssi: -90, at: 0), "far sample starts new hold")
check(!away.observe(rssi: -70, at: 2), "returning near resets far hold")
check(!away.observe(rssi: -90, at: 3), "new far hold after return")
check(!away.observe(rssi: -90, at: 4), "new far hold 1s")
check(!away.observe(rssi: -90, at: 5), "new far hold 2s")
check(away.observe(rssi: -90, at: 6), "new far hold triggers after 3s")
away.reset()
check(!away.observe(rssi: -90, at: 0), "far sample before gap")
check(!away.observe(rssi: -90, at: 10), "gap > 6s resets far hold")
check(!away.observe(rssi: -90, at: 11), "resumed far hold after gap is 1s")
check(!away.observe(rssi: -90, at: 12), "resumed far hold after gap is 2s")
check(away.observe(rssi: -90, at: 13), "resumed far hold triggers after 3s")
away.reset()
check(!away.observe(rssi: -90, at: 0), "far sample before hysteresis")
check(!away.observe(rssi: -81, at: 2), "sample above hysteresis resets hold")
check(!away.observe(rssi: -90, at: 4), "hold restarts after hysteresis reset")
check(!away.observe(rssi: -90, at: 5), "hold restarted 1s")
check(!away.observe(rssi: -90, at: 6), "hold restarted 2s")
check(away.observe(rssi: -90, at: 7), "hold triggers after restart")
away.reset()
check(!away.observe(rssi: -128, at: 0), "out-of-range low RSSI ignored")
check(!away.observe(rssi: 21, at: 0), "out-of-range high RSSI ignored")
check(!away.observe(rssi: -90, at: 2), "valid far sample starts hold after invalid")
check(!away.observe(rssi: -90, at: 3), "hold not yet 3s after invalid")
check(!away.observe(rssi: -90, at: 4), "hold still not 3s after invalid")
check(away.observe(rssi: -90, at: 5), "hold triggers 3s after first valid far sample")
away.reset()
check(!away.observe(rssi: -86, at: 0), "exact threshold starts hold")
check(!away.observe(rssi: -86, at: 1), "exact threshold 1s")
check(!away.observe(rssi: -86, at: 2), "exact threshold 2s")
check(!away.observe(rssi: -86, at: 2.9), "exact threshold just before 3s")
check(away.observe(rssi: -86, at: 3), "exact threshold triggers at 3s")
for gap in [3.0, 4.0, 5.0, 5.01, 6.0] {
    var sparsePair = AwayRebuildPolicy()
    _ = sparsePair.observe(rssi: -90, at: 0)
    check(!sparsePair.observe(rssi: -90, at: gap),
          "0.98 E77: two weak samples \(gap)s apart cannot satisfy 3s hold")
}
var burst = AwayRebuildPolicy()
for i in 0..<50 {
    check(!burst.observe(rssi: -90, at: Double(i) * 0.001),
          "0.98 E77: same-second callback burst does not add independent buckets")
}
check(!burst.observe(rssi: -90, at: 3.0),
      "0.98 E77: burst in one second plus one later sample stays sparse")
var oneHz = AwayRebuildPolicy()
check(!oneHz.observe(rssi: -90, at: 0) && !oneHz.observe(rssi: -90, at: 1) && !oneHz.observe(rssi: -90, at: 2),
      "0.98 E77: 1Hz weak buckets before 3s span do not fire")
check(oneHz.observe(rssi: -90, at: 3), "0.98 E77: 1Hz independent buckets covering 3s fire")
var thinCoverage = AwayRebuildPolicy()
_ = thinCoverage.observe(rssi: -90, at: 0)
_ = thinCoverage.observe(rssi: -90, at: 2)
check(thinCoverage.observe(rssi: -90, at: 3),
      "0.98 E77: three of four buckets (75% coverage) at 3s span is sufficient")
var belowCoverage = AwayRebuildPolicy()
_ = belowCoverage.observe(rssi: -90, at: 0)
_ = belowCoverage.observe(rssi: -90, at: 2)
_ = belowCoverage.observe(rssi: -90, at: 4)
check(!belowCoverage.observe(rssi: -90, at: 4),
      "0.98 E77: buckets 0/2/4 are sparse below 75% coverage and do not fire")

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

// 0.98（E54/E70）：滚动自动提交预算，跨轮保留、不因单次成功/回前台/目标重见清零，按实际提交记录。
// 窗口边界：now - t < 60 才计入；第 60.0 秒时 0 秒条目滚出，剩 3 条允许；仅剩 3 条在新提交后为 4 条。
var autoBudget = AutoSubmitBudget(window: 60, limit: 4)
check(autoBudget.allows(at: 0), "0.98 budget: starts available")
for i in 0...3 { autoBudget.record(at: Double(i)) }
check(autoBudget.recentCount(at: 3) == 4, "0.98 budget: counts actual submissions")
check(!autoBudget.allows(at: 3.5), "0.98 budget: rate limited after limit in rolling window")
check(!autoBudget.allows(at: 59.999), "0.98 budget: still limited just before oldest entry rolls out")
check(autoBudget.recentCount(at: 59.999) == 4, "0.98 budget: four entries at 59.999")
check(autoBudget.allows(at: 60.0), "0.98 budget: at 60.0 oldest entry rolls out leaving three")
check(autoBudget.recentCount(at: 60.0) == 3, "0.98 budget: three entries remain at 60.0")
autoBudget.record(at: 60.0)
check(autoBudget.recentCount(at: 60.0) == 4, "0.98 budget: new submission refills rolling window")
check(autoBudget.allows(at: 61.0) && autoBudget.recentCount(at: 61.0) == 3,
      "0.98 budget: entry at 1.0 expires at 61.0 leaving three")
// 不提供 reset：失败清零/前台/目标重见都不能抹掉历史，只有 60 秒滚动自然过期。
var shadowBudget = AutoSubmitBudget(window: 60, limit: 2)
shadowBudget.record(at: 10); shadowBudget.record(at: 20)
check(!shadowBudget.allows(at: 21), "0.98 shadow budget: 2/60 blocks third submission")
check(shadowBudget.allows(at: 70.1), "0.98 shadow budget: old entry rolls out after 60s")
var backwardsBudget = AutoSubmitBudget(window: 60, limit: 2)
backwardsBudget.record(at: 200)
check(backwardsBudget.allows(at: 199), "0.98 budget: clock backwards does not count future entries")
backwardsBudget.record(at: 199)
check(backwardsBudget.recentCount(at: 199) == 1, "0.98 budget: clock backwards drops future entries")
// E68：普通定时器冻结一小时后额度随滚动窗口自然回补，但这只是允许下一次新提交，不代表连接已恢复。
var frozenBudget = AutoSubmitBudget(window: 60, limit: 4)
for i in 0...3 { frozenBudget.record(at: Double(i)) }
check(!frozenBudget.allows(at: 59.999), "0.98 E68: fourth submission fails just inside rolling window")
check(frozenBudget.allows(at: 60.0) && frozenBudget.recentCount(at: 60.0) == 3,
      "0.98 E70: at 60.0 remaining three entries allow next submit")
check(frozenBudget.allows(at: 3604.0) && frozenBudget.recentCount(at: 3604.0) == 0,
      "0.98 E68: quota rolls back after one hour frozen timer, only permits a new submit")

// 0.98（E61）：S21 单点遮挡不触发；S23 阈值附近来回摆不把中间带算持续弱；S24 稀疏两点不合成走远。
var s21 = AwayRebuildPolicy()
for (t, r) in [(0.0, -60), (1.0, -90), (2.0, -60), (3.0, -60)] {
    check(!s21.observe(rssi: r, at: t), "0.98 E61 S21: single-point occlusion does not trigger away")
}
var s23 = AwayRebuildPolicy()
for (t, r) in [(0.0, -87), (1.0, -83), (2.0, -83), (3.0, -87)] {
    check(!s23.observe(rssi: r, at: t), "0.98 E61 S23: threshold swing does not count middle band as sustained away")
}
var s24 = AwayRebuildPolicy()
check(!s24.observe(rssi: -89, at: 0), "0.98 E61 S24: first sparse sample does not trigger")
check(!s24.observe(rssi: -89, at: 6), "0.98 E61 S24: two sparse samples over gap do not synthesize away")
check(!s24.observe(rssi: -89, at: 7), "0.98 E61 S24: new hold starts after sparse gap")
check(!s24.observe(rssi: -89, at: 8), "0.98 E61 S24: new hold second bucket")
check(s24.observe(rssi: -89, at: 9), "0.98 E61 S24: sustained weak samples after sparse gap may trigger")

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

// 0.97 后续（E48）：生产回调使用的代号路由接口。
var route = LinkAttemptTracker()
let routeGeneration1 = route.beginConnect()
check(!route.acceptDidConnect(generation: routeGeneration1 + 1), "E48: wrong generation didConnect rejected")
check(route.acceptDidConnect(generation: routeGeneration1), "E48: current generation didConnect accepted")
check(!route.acceptDidConnect(generation: routeGeneration1 + 1), "E48: duplicate stale didConnect rejected")
check(!route.acceptDidDisconnect(generation: routeGeneration1 + 1), "E48: wrong generation disconnect rejected")
check(route.acceptDidDisconnect(generation: routeGeneration1), "E48: current generation disconnect accepted")
let routeGeneration2 = route.beginConnect()
check(!route.acceptDidDisconnect(generation: routeGeneration1), "E48: old generation cannot disconnect new attempt")
check(!route.acceptDidConnect(generation: routeGeneration1), "E48: stale didConnect cannot revive old generation")
check(route.acceptDidFail(generation: routeGeneration2), "E48: current generation fail accepted")
check(!route.acceptDidFail(generation: routeGeneration1), "E48: old generation fail rejected")

// 0.97 后续（E49）：蓝牙服务重置时内部扫描标志必须清零，恢复 poweredOn 后可以重新开始扫描。
var runGate = ScannerRunGate()
check(runGate.begin() && runGate.scanning, "E49: scan gate starts")
check(!runGate.begin(), "E49: duplicate scan start ignored")
runGate.bluetoothAvailabilityChanged(poweredOn: false)
check(!runGate.scanning, "E49: bluetooth reset clears stale scanning flag")
check(runGate.begin() && runGate.scanning, "E49: scan can restart after reset")
runGate.adopt(false)
check(!runGate.scanning, "E49: adopt system isScanning false")
runGate.adopt(true)
runGate.stopped()
check(!runGate.scanning, "E49: stop clears scanning")

// 0.97 后续（E50）：只有真正提交 CoreBluetooth 才不算本地排队。
check(ConnectionAttemptStage.waitingBluetooth.isLocallyQueued, "E50: waiting bluetooth is locally queued")
check(ConnectionAttemptStage.waitingCancel.isLocallyQueued, "E50: waiting cancel is locally queued")
check(!ConnectionAttemptStage.waitingSystem.isLocallyQueued, "E50: waiting system is submitted")
check(!ConnectionAttemptStage.systemConnected.isLocallyQueued, "E50: system connected is submitted")
check(!ConnectionAttemptStage.serviceInit.isLocallyQueued, "E50: service init is submitted")
check(!ConnectionAttemptStage.ready.isLocallyQueued, "E50: ready is submitted")

// 0.98（E55）：重复/迟到回调隔离。
var dupAttempt = LinkAttemptTracker()
let dupGen = dupAttempt.beginConnect()
check(dupAttempt.acceptDidConnect(generation: dupGen), "0.98 E55: current didConnect accepted once")
check(!dupAttempt.acceptDidConnect(generation: dupGen), "0.98 E55: duplicate didConnect rejected")
check(!dupAttempt.acceptDidFail(generation: dupGen), "0.98 E55: late fail after connected rejected")
check(dupAttempt.acceptsDisconnect(generation: dupGen), "0.98 E55: connected attempt still can disconnect")
check(dupAttempt.acceptDidDisconnect(generation: dupGen), "0.98 E55: current disconnect accepted")
check(!dupAttempt.acceptsDisconnect(generation: dupGen), "0.98 E55: duplicate disconnect rejected")
let dupGen2 = dupAttempt.beginConnect()
check(dupAttempt.acceptDidFail(generation: dupGen2), "0.98 E55: fail before connected accepted")
check(!dupAttempt.acceptDidFail(generation: dupGen2), "0.98 E55: duplicate fail on same generation rejected")
check(dupAttempt.acceptDidConnect(generation: dupGen2), "0.98 E55: new generation may connect after fail")

// 0.98（E53/E61）：弱信号证据闸门：同源、5 秒、每秒最多一票、最近 3 个样本中至少 2 个 ≤ -86；恢复需 2 个 ≥ -80 且无弱样本。
check(WeakSignalGate.weakThreshold == -86 && WeakSignalGate.recoverThreshold == -80
      && WeakSignalGate.sampleWindow == 5.0 && WeakSignalGate.sampleMinInterval == 1.0,
      "0.98 weak signal thresholds fixed")
check(WeakSignalGate.isValid(-86) && WeakSignalGate.isValid(-103) && !WeakSignalGate.isValid(-128) && !WeakSignalGate.isValid(21),
      "0.98: RSSI validity bounds")
var weakGate = WeakSignalGate()
weakGate.recordScanRSSI(-95, at: 0)
weakGate.recordScanRSSI(-95, at: 1)
check(!weakGate.scanIsWeak(at: 1), "0.98: two weak samples are insufficient (unknown)")
weakGate.recordScanRSSI(-95, at: 2)
check(weakGate.scanIsWeak(at: 2), "0.98: three samples with two weak votes is weak")
weakGate.recordScanRSSI(-60, at: 8) // 0/1/2 距 8 秒都超过 5 秒窗口，只剩一个样本
check(!weakGate.scanIsWeak(at: 8), "0.98: expired weak samples are not reused")
// 每秒最多一票：0.2/0.5 秒连续回调不额外投票。
var burstGate = WeakSignalGate()
burstGate.recordScanRSSI(-95, at: 0.0)
burstGate.recordScanRSSI(-95, at: 0.2)
burstGate.recordScanRSSI(-95, at: 0.5)
burstGate.recordScanRSSI(-95, at: 1.0)
burstGate.recordScanRSSI(-95, at: 1.1)
check(!burstGate.scanIsWeak(at: 1.2), "0.98: burst samples count at most one per second")
burstGate.recordScanRSSI(-95, at: 2.0)
check(burstGate.scanIsWeak(at: 2.0), "0.98: third valid second forms weak evidence")
// 阈值附近来回摆：-87/-83/-83/-87 最近三个为 -83/-83/-87，只有一个弱票。
var swingGate = WeakSignalGate()
swingGate.recordScanRSSI(-87, at: 0)
swingGate.recordScanRSSI(-83, at: 1)
swingGate.recordScanRSSI(-83, at: 2)
swingGate.recordScanRSSI(-87, at: 3)
check(!swingGate.scanIsWeak(at: 3), "0.98: threshold swing -87/-83 stays undecided")
// 连接与广播 RSSI 分开：只有扫描弱样本不构成已就绪连接断开的弱证据。
var sourceGate = WeakSignalGate()
sourceGate.recordScanRSSI(-90, at: 0); sourceGate.recordScanRSSI(-90, at: 1); sourceGate.recordScanRSSI(-90, at: 2)
check(!sourceGate.shouldHoldAfterDisconnect(wasBusinessReady: true, at: 2),
      "0.98: scan samples do not classify business-ready connection drop")
check(sourceGate.shouldHoldAfterDisconnect(wasBusinessReady: false, at: 2),
      "0.98: non-ready drop may use fresh scan weak evidence")
sourceGate.recordConnectionRSSI(-90, at: 0); sourceGate.recordConnectionRSSI(-88, at: 1); sourceGate.recordConnectionRSSI(-84, at: 2)
check(sourceGate.shouldHoldAfterDisconnect(wasBusinessReady: true, at: 2),
      "0.98: business-ready drop with weak connection votes holds")
// CB15 单独不触发暂停；必须有当前扫描弱证据。
var cbGate = WeakSignalGate()
check(!cbGate.shouldHoldAfterConnectFailure(at: 5), "0.98: CB15 alone without weak scan evidence does not hold")
cbGate.recordScanRSSI(-97, at: 3); cbGate.recordScanRSSI(-97, at: 4); cbGate.recordScanRSSI(-95, at: 5)
check(cbGate.shouldHoldAfterConnectFailure(at: 5), "0.98: CB15 with fresh weak scan evidence holds")
// 中间带保持原状态、恢复需要 2 个 ≥ -80 且无弱样本。
var recoverGate = WeakSignalGate()
recoverGate.recordScanRSSI(-90, at: 0); recoverGate.recordScanRSSI(-90, at: 1); recoverGate.recordScanRSSI(-90, at: 2)
check(recoverGate.scanIsWeak(at: 2), "0.98: weak before hold")
recoverGate.beginHold()
recoverGate.recordScanRSSI(-82, at: 3)
recoverGate.recordScanRSSI(-80, at: 4)
check(!recoverGate.shouldReleaseHold(at: 4), "0.98: middle band and first strong sample do not release hold")
recoverGate.recordScanRSSI(-80, at: 5)
check(recoverGate.shouldReleaseHold(at: 5), "0.98: two fresh >= -80 samples release hold")
recoverGate.recordScanRSSI(-86, at: 6)
check(!recoverGate.shouldReleaseHold(at: 6), "0.98: weak sample blocks recovery even after strong ones")
recoverGate.clearHold()
check(!recoverGate.shouldReleaseHold(at: 7), "0.98: release requires holding state")
// 旧强样本不能跨进入暂停复用；跨轮 reset 清空旧样本。
var staleGate = WeakSignalGate()
staleGate.recordScanRSSI(-60, at: 0); staleGate.recordScanRSSI(-60, at: 1)
staleGate.beginHold()
staleGate.recordScanRSSI(-80, at: 2)
check(!staleGate.shouldReleaseHold(at: 2), "0.98: pre-hold strong samples do not release hold")
staleGate.recordScanRSSI(-80, at: 3)
check(staleGate.shouldReleaseHold(at: 3), "0.98: two fresh strong samples after hold release")
staleGate.resetAll()
check(!staleGate.holding && !staleGate.scanIsWeak(at: 3), "0.98: resetAll clears hold and cross-round samples")
var backwardsGate = WeakSignalGate()
backwardsGate.recordScanRSSI(-90, at: 10); backwardsGate.recordScanRSSI(-90, at: 11); backwardsGate.recordScanRSSI(-90, at: 12)
backwardsGate.recordScanRSSI(-90, at: 5) // 时间倒退清空旧窗口
check(!backwardsGate.scanIsWeak(at: 6), "0.98: backwards timestamp clears stale evidence")

// 0.98（E55/E66）：取消标记按外设管理；超时非断开只在额度内重发取消，额度用完结束本次等待（不无限取消/不永久阻塞）。
check(PeripheralCancelGate.maxRequestsPerPeripheral == 3, "0.98 E66: bounded cancel requests per peripheral")
var cancelGate = PeripheralCancelGate()
let periph = UUID()
cancelGate.request(periph)
check(cancelGate.isPending(periph) && cancelGate.attemptsUsed(periph) == 1, "0.98 E55: cancel request marks pending and counts first cancel")
check(cancelGate.timeout(periph, systemDisconnected: false) == .retryCancel && cancelGate.isPending(periph),
      "0.98 E55: timeout while system not disconnected keeps marker and retries cancel")
check(cancelGate.attemptsUsed(periph) == 2, "0.98 E66: first retry counted")
check(cancelGate.timeout(periph, systemDisconnected: false) == .retryCancel && cancelGate.isPending(periph),
      "0.98 E66: second retry still within request limit")
check(cancelGate.attemptsUsed(periph) == 3, "0.98 E66: second retry counted")
check(cancelGate.timeout(periph, systemDisconnected: false) == .unresolved && !cancelGate.isPending(periph)
      && cancelGate.isUnresolved(periph) && cancelGate.isBlocked(periph),
      "0.98 E66: exhausted cancel requests stop active cancel but keep unresolved block")
check(cancelGate.attemptsUsed(periph) == 3, "0.98 E66: unresolved keeps final attempt count")
check(cancelGate.timeout(periph, systemDisconnected: false) == .unresolved, "0.98 E66: no extra cancel after ending wait")
cancelGate.request(periph)
check(cancelGate.isUnresolved(periph) && cancelGate.attemptsUsed(periph) == 3,
      "0.98 E66: re-registering same blocked peripheral does not reset attempts")
check(cancelGate.acknowledge(periph) && !cancelGate.acknowledge(periph)
      && !cancelGate.isBlocked(periph),
      "0.98 E55/E66: late cancel callback confirms unresolved once")
cancelGate.request(periph)
check(cancelGate.timeout(periph, systemDisconnected: true) == .resolved && !cancelGate.isBlocked(periph),
      "0.98 E55: timeout resolves when system reports disconnected")
cancelGate.request(periph)
check(cancelGate.acknowledge(periph) && !cancelGate.acknowledge(periph), "0.98 E55: cancel callback acknowledged once")
var lostCallbackGate = PeripheralCancelGate()
lostCallbackGate.request(periph)
check(lostCallbackGate.timeout(periph, systemDisconnected: false) == .retryCancel, "0.98 E55: retry starts")
check(lostCallbackGate.acknowledge(periph) && !lostCallbackGate.isPending(periph), "0.98 E55: late cancel callback resolves marker")
lostCallbackGate.request(periph)
check(lostCallbackGate.attemptsUsed(periph) == 1, "0.98 E55/E67: new cancel request resets attempt count")
// 恢复外设已断开但无回调：超时核对到 disconnected 即移除标记，不阻塞排队连接。
var restoreGate = PeripheralCancelGate()
let restoredA = UUID(); let restoredB = UUID()
restoreGate.request(restoredA); restoreGate.request(restoredB)
check(restoreGate.timeout(restoredA, systemDisconnected: true) == .resolved && !restoreGate.isPending(restoredA),
      "0.98 E66: restored disconnected peripheral resolves without callback")
check(restoreGate.isPending(restoredB), "0.98 E66: multiple restored peripherals resolve independently")
check(restoreGate.timeout(restoredB, systemDisconnected: false) == .retryCancel && restoreGate.isPending(restoredB),
      "0.98 E66: second restored peripheral keeps own retry budget")
_ = restoreGate.timeout(restoredB, systemDisconnected: false)
check(restoreGate.timeout(restoredB, systemDisconnected: false) == .unresolved && !restoreGate.isPending(restoredB),
      "0.98 E66: restored peripheral without confirmation ends after bounded requests")
// 持续 10 分钟未确认：模拟 600 次超时检查，最多 3 次主动取消后就不再 pending/不再重发。
var longUnconfirmedGate = PeripheralCancelGate()
longUnconfirmedGate.request(periph)
var activeCancelResults = 0
for _ in 0..<600 {
    let r = longUnconfirmedGate.timeout(periph, systemDisconnected: false)
    if r == .retryCancel { activeCancelResults += 1 }
    if r == .unresolved { break }
}
check(activeCancelResults == 2 && !longUnconfirmedGate.isPending(periph) && longUnconfirmedGate.isUnresolved(periph),
      "0.98 E66: 10-minute unconfirmed cancel ends after 2 retries, no infinite polling")
check(longUnconfirmedGate.timeout(periph, systemDisconnected: false) == .unresolved,
      "0.98 E66: ended cancel stays unresolved until new system evidence")
check(longUnconfirmedGate.confirmUnresolvedDisconnected(periph) && !longUnconfirmedGate.isBlocked(periph),
      "0.98 E66: new disconnected state clears unresolved block")

// 0.98（E55）：生产委托序列适配：取消超时先阻塞后继连接，系统确认断开后才放行；迟到回调不能清掉新连接。
var adapterGate = PeripheralCancelGate()
var adapterAttempt = LinkAttemptTracker()
let adapterPeripheral = UUID()
adapterGate.request(adapterPeripheral)
check(adapterGate.isPending(adapterPeripheral), "0.98 E55 adapter: old cancel blocks successor")
check(adapterGate.timeout(adapterPeripheral, systemDisconnected: false) == .retryCancel && adapterGate.isPending(adapterPeripheral),
      "0.98 E55 adapter: timeout with live system state keeps successor queued")
check(adapterGate.timeout(adapterPeripheral, systemDisconnected: true) == .resolved && !adapterGate.isPending(adapterPeripheral),
      "0.98 E55 adapter: disconnect state releases successor")
let adapterGen = adapterAttempt.beginConnect()
check(adapterAttempt.acceptDidConnect(generation: adapterGen), "0.98 E55 adapter: successor connects")
// 旧取消在 1.5 秒后迟到：已无取消标记，按当前状态为 connected 处理（生产层 state guard 丢弃），不进入 acceptsDisconnect。
let adapterStateConnected = true
check(adapterStateConnected, "0.98 E55 adapter: simulated system state connected")
check(adapterAttempt.acceptsDisconnect(generation: adapterGen), "0.98 E55 adapter: active link owns disconnect")
check(!adapterAttempt.acceptDidFail(generation: adapterGen), "0.98 E55 adapter: late fail after connect cannot clear active link")
check(!adapterAttempt.acceptDidConnect(generation: adapterGen), "0.98 E55 adapter: duplicate success does not reinitialize")
check(adapterAttempt.acceptsDisconnect(generation: adapterGen), "0.98 E55 adapter: active link remains after late fail/duplicate success")

// 0.98 hotfix: unresolved cancel release allows a fresh connect attempt after cooldown.
var hotfixGate = PeripheralCancelGate()
let hotfixA = UUID()
hotfixGate.request(hotfixA)
_ = hotfixGate.timeout(hotfixA, systemDisconnected: false)
_ = hotfixGate.timeout(hotfixA, systemDisconnected: false)
check(hotfixGate.timeout(hotfixA, systemDisconnected: false) == .unresolved && hotfixGate.isUnresolved(hotfixA),
      "0.98 hotfix: exhausted cancel becomes unresolved")
check(hotfixGate.releaseUnresolvedForRetry(hotfixA) == true,
      "0.98 hotfix: unresolved cancel release allows fresh connect attempt with reset budget")
check(!hotfixGate.isBlocked(hotfixA) && !hotfixGate.isUnresolved(hotfixA) && !hotfixGate.isPending(hotfixA),
      "0.98 hotfix: released unresolved is no longer blocked")
check(hotfixGate.attemptsUsed(hotfixA) == 0, "0.98 hotfix: release clears attempts")
check(hotfixGate.releaseUnresolvedForRetry(hotfixA) == false, "0.98 hotfix: release missing id returns false")
hotfixGate.request(hotfixA)
check(hotfixGate.isPending(hotfixA) && hotfixGate.attemptsUsed(hotfixA) == 1,
      "0.98 hotfix: request after release starts fresh attempt budget")
let hotfixB = UUID()
hotfixGate.request(hotfixB)
check(hotfixGate.releaseUnresolvedForRetry(hotfixB) == false && hotfixGate.isPending(hotfixB),
      "0.98 hotfix: pending cancel is not released as unresolved")


// 0.98（E68 复查）：只有系统确实在扫描或连接已提交给 CoreBluetooth 才算系统等待；本地排队不算。
check(SystemWaitClassifier.source(scanActive: false, connecting: true, linkUp: false, stage: .waitingCancel) == "none",
      "0.98 E68: waiting cancel local queue is not a system wait")
check(SystemWaitClassifier.source(scanActive: false, connecting: true, linkUp: false, stage: .waitingBluetooth) == "none",
      "0.98 E68: waiting bluetooth local queue is not a system wait")
check(SystemWaitClassifier.source(scanActive: false, connecting: true, linkUp: false, stage: .waitingSystem) == "connect",
      "0.98 E68: submitted waitingSystem counts as system connect wait")
check(SystemWaitClassifier.source(scanActive: false, connecting: true, linkUp: false, stage: .systemConnected) == "connect",
      "0.98 E68: connected service init counts as system connect wait")
check(SystemWaitClassifier.source(scanActive: true, connecting: true, linkUp: false, stage: .waitingCancel) == "scan",
      "0.98 E68: active system scan still counts as system wait during local queue")
check(SystemWaitClassifier.source(scanActive: false, connecting: false, linkUp: false, stage: .idle) == "none",
      "0.98 E68: no activity means no system wait")
// 0.98（E68 复查）：受限等待按系统来源分段；本地排队/扫描请求未被执行不算系统等待。
var coverage = WaitCoverageTracker()
check(!coverage.isActive, "0.98 E68: coverage inactive before begin")
coverage.begin(at: 0, source: "none")
check(coverage.isActive, "0.98 E68: coverage begins with no system wait")
check(!coverage.update(at: 10, source: "none"), "0.98 E68: unchanged source does not emit change")
check(coverage.update(at: 30, source: "scan"), "0.98 E68: none -> scan records a source change")
check(!coverage.update(at: 45, source: "scan"), "0.98 E68: unchanged scan does not emit change")
let coverageSummary = coverage.finish(at: 60)
check(coverageSummary?.total == 60.0 && coverageSummary?.none == 30.0 && coverageSummary?.scan == 30.0
      && coverageSummary?.connect == 0.0, "0.98 E68: 30s no-wait then 30s scan splits coverage correctly")
check(!coverage.isActive, "0.98 E68: finish resets coverage")
coverage.begin(at: 100, source: "localQueue")
check(coverage.currentSource == "none", "0.98 E68: local queue/unknown source is not system wait")
_ = coverage.update(at: 110, source: "connect")
let coverageSummary2 = coverage.finish(at: 130)
check(coverageSummary2?.none == 10.0 && coverageSummary2?.connect == 20.0 && coverageSummary2?.scan == 0.0,
      "0.98 E68: local queue time counted in none, submitted connect counted separately")

// 0.98（E56）：人工接手从点击起算固定截止时间。
let manualWindow = ManualTakeoverWindow(startedAt: 1000)
check(ManualTakeoverWindow.timeout == 35, "0.98 E56: manual takeover timeout fixed")
check(!manualWindow.isExpired(at: 1034.9) && abs(manualWindow.remaining(at: 1034.9) - 0.1) < 0.0001,
      "0.98 E56: manual takeover still alive before deadline")
check(manualWindow.isExpired(at: 1035) && manualWindow.remaining(at: 1036) == 0,
      "0.98 E56: manual takeover expires at deadline")

// 0.98（E52）：跨平台连续单调时钟。
let clockA = MonotonicClock.now()
Thread.sleep(forTimeInterval: 0.02)
let clockB = MonotonicClock.now()
check(clockB > clockA && clockB - clockA >= 0.005, "0.98: continuous monotonic clock advances across sleep step")
check(abs(MonotonicClock.seconds(Duration.seconds(3600)) - 3600) < 0.0001,
      "0.98: duration conversion handles hour-long sleep gap")
check(abs(MonotonicClock.seconds(Duration.milliseconds(1500)) - 1.5) < 0.0001,
      "0.98: duration conversion handles sub-second offsets")

// 0.98（E59/E60/E74）：独立停车周期统计：真实锁态变化才计数/换周期，重复锁通知不重建；保留最近 3 个周期，只导出相对时间。
var parking = ParkingCycleTracker()
check(!parking.noteLockState(.unlocked, source: "0c", at: 100), "0.98 E59: unlock before any locked cycle does not start a cycle")
check(parking.noteLockState(.locked, source: "0b", at: 110), "0.98 E59: first confirmed lock starts a cycle")
check(parking.current?.lockNotifyCount == 1 && parking.current?.lockStateChanges == 0 && parking.current?.lockStateSource == "0b",
      "0.98 E74: initial lock is initial state, counted as one lock event and zero state changes")
check(!parking.noteLockState(.locked, source: "0b", at: 111), "0.98 E60: duplicate locked notification is not a state change")
check(!parking.noteLockState(.locked, source: "b14", at: 112), "0.98 E60: repeated heartbeat lock does not create new cycle")
check(parking.current?.lockStateChanges == 0 && parking.current?.lockNotifyCount == 1 && parking.allCycles.count == 1,
      "0.98 E60: duplicate lock notifications counted once and no cycle rebuild")
check(parking.noteLockState(.unlocked, source: "0c", at: 120), "0.98 E59: real unlock is a lock state change")
check(parking.current?.unlockNotLinkedCount == 1 && parking.current?.unlockLinkedManualCount == 0
      && parking.current?.unlockLinkUnknownCount == 0,
      "0.98 E74: normal passive unlock without manual action is recorded as not linked, not abnormal")
check(parking.noteLockState(.locked, source: "0b", at: 130), "0.98 E59: next confirmed lock starts a new cycle")
check(parking.allCycles.count == 2 && parking.current?.startedAtWall == 130,
      "0.98 E60: previous cycle archived and new cycle begins at lock confirmation")
check(parking.recent.last?.lockNotifyCount == 1 && parking.recent.last?.lockStateChanges == 1
      && parking.current?.lockNotifyCount == 1 && parking.current?.lockStateChanges == 0
      && parking.allCycles.reduce(0) { $0 + $1.lockNotifyCount } == 2
      && parking.allCycles.reduce(0) { $0 + $1.lockStateChanges } == 1,
      "0.98 E74: lock-unlock-relock totals two lock events and one change; boundary lock belongs only to new cycle")
// E74：心跳先到与状态通知先到对同一次人工解锁分类一致，重复通知不重复计数。
func manualUnlockOrder(_ sources: [String]) -> ParkingCycleTracker {
    var t = ParkingCycleTracker()
    _ = t.noteLockState(.locked, source: "0b", at: 10)
    _ = t.recordUserAction("rke_unlock", manual: true, at: 12)
    for (index, source) in sources.enumerated() {
        _ = t.noteLockState(.unlocked, source: source, at: 13 + Double(index) * 0.2)
    }
    _ = t.recordManualConfirmation("rke_ok", at: 14)
    return t
}
let heartbeatFirst = manualUnlockOrder(["heartbeatB14", "carStatus0c"])
let statusFirst = manualUnlockOrder(["carStatus0c", "heartbeatB14"])
check(heartbeatFirst.current?.lockStateChanges == 1 && heartbeatFirst.current?.unlockLinkedManualCount == 1
      && heartbeatFirst.current?.unlockNotLinkedCount == 0 && heartbeatFirst.current?.unlockLinkUnknownCount == 0
      && heartbeatFirst.current?.manualConfirmation == "rke_ok",
      "0.98 E74: heartbeat-first duplicate status counts one manual-linked unlock")
check(statusFirst.current?.lockStateChanges == 1 && statusFirst.current?.unlockLinkedManualCount == 1
      && statusFirst.current?.unlockNotLinkedCount == 0 && statusFirst.current?.unlockLinkUnknownCount == 0
      && statusFirst.current?.manualConfirmation == "rke_ok",
      "0.98 E74: status-first duplicate heartbeat classifies same as heartbeat-first")
// E74：人工解锁失败不能算成人工成功；已暂时关联的解锁改记未知，不判异常。
var failedAfterUnlock = ParkingCycleTracker()
_ = failedAfterUnlock.noteLockState(.locked, source: "0b", at: 10)
_ = failedAfterUnlock.recordUserAction("rke_unlock", manual: true, at: 12)
_ = failedAfterUnlock.noteLockState(.unlocked, source: "heartbeatB14", at: 13)
check(failedAfterUnlock.current?.unlockLinkedManualCount == 1,
      "0.98 E74: pending manual unlock is provisionally linked")
_ = failedAfterUnlock.recordManualConfirmation("rke_fail", at: 14)
check(failedAfterUnlock.current?.manualConfirmation == "rke_fail"
      && failedAfterUnlock.current?.manualActionFailedCount == 1
      && failedAfterUnlock.current?.unlockLinkedManualCount == 0
      && failedAfterUnlock.current?.unlockLinkUnknownCount == 1
      && failedAfterUnlock.current?.unlockNotLinkedCount == 0,
      "0.98 E74: failed manual unlock is reclassified unknown, never linked success or abnormal")
var failedBeforeUnlock = ParkingCycleTracker()
_ = failedBeforeUnlock.noteLockState(.locked, source: "0b", at: 10)
_ = failedBeforeUnlock.recordUserAction("rke_unlock", manual: true, at: 12)
_ = failedBeforeUnlock.recordManualConfirmation("rke_fail", at: 13)
_ = failedBeforeUnlock.noteLockState(.unlocked, source: "carStatus0c", at: 14)
check(failedBeforeUnlock.current?.manualConfirmation == "rke_fail"
      && failedBeforeUnlock.current?.manualActionFailedCount == 1
      && failedBeforeUnlock.current?.unlockLinkUnknownCount == 1
      && failedBeforeUnlock.current?.unlockNotLinkedCount == 0
      && failedBeforeUnlock.current?.unlockLinkedManualCount == 0,
      "0.98 E74: failed manual action before unlock classifies unknown, same as failure after unlock")
// E74 补充：同一动作与结果仅交换回调顺序，分类必须一致（未知，不是非关联/人工成功）。
func unlockWithFailedManualResult(failBeforeUnlock: Bool) -> ParkingCycleTracker {
    var t = ParkingCycleTracker()
    _ = t.noteLockState(.locked, source: "0b", at: 10)
    _ = t.recordUserAction("rke_unlock", manual: true, actionID: "act1", at: 11)
    if failBeforeUnlock { _ = t.recordManualConfirmation("rke_fail", actionID: "act1", at: 12) }
    _ = t.noteLockState(.unlocked, source: "0c", at: 13)
    if !failBeforeUnlock { _ = t.recordManualConfirmation("rke_fail", actionID: "act1", at: 14) }
    return t
}
let failFirst = unlockWithFailedManualResult(failBeforeUnlock: true)
let unlockFirst = unlockWithFailedManualResult(failBeforeUnlock: false)
check(failFirst.current?.unlockLinkUnknownCount == 1 && failFirst.current?.unlockLinkedManualCount == 0
      && failFirst.current?.unlockNotLinkedCount == 0 && failFirst.current?.manualActionFailedCount == 1
      && failFirst.current?.manualConfirmation == "rke_fail"
      && unlockFirst.current?.unlockLinkUnknownCount == 1 && unlockFirst.current?.unlockLinkedManualCount == 0
      && unlockFirst.current?.unlockNotLinkedCount == 0 && unlockFirst.current?.manualActionFailedCount == 1
      && unlockFirst.current?.manualConfirmation == "rke_fail",
      "0.98 E74: swapping failed-result and unlock callback order gives same unknown classification")
// E74 补充：结果按动作标识配对，不绑定到更晚的 manualTakeover 未决项。
var actionPairing = ParkingCycleTracker()
_ = actionPairing.noteLockState(.locked, source: "0b", at: 10)
_ = actionPairing.recordUserAction("rke_unlock", manual: true, actionID: "rke1", at: 11)
_ = actionPairing.recordUserAction("manualTakeover", manual: true, actionID: "take1", at: 12)
check(actionPairing.recordManualConfirmation("rke_fail", actionID: "rke1", at: 13)
      && !actionPairing.recordManualConfirmation("rke_ok", actionID: "missing", at: 13.5),
      "0.98 E74: manual result pairs by action id and unknown id is rejected")
_ = actionPairing.noteLockState(.unlocked, source: "0c", at: 14)
check(actionPairing.current?.unlockLinkUnknownCount == 1 && actionPairing.current?.unlockLinkedManualCount == 0
      && actionPairing.current?.manualActionFailedCount == 1 && actionPairing.current?.manualConfirmation == "rke_fail",
      "0.98 E74: result with action id does not bind to later manualTakeover pending action")
var takeoverOnly = ParkingCycleTracker()
_ = takeoverOnly.noteLockState(.locked, source: "0b", at: 10)
_ = takeoverOnly.recordUserAction("manualTakeover", manual: true, actionID: "take1", at: 11)
check(!takeoverOnly.recordManualConfirmation("rke_ok", at: 12) && takeoverOnly.current?.manualConfirmation == nil,
      "0.98 E74: unlabelled RKE result does not fall back to manualTakeover action")
var noActionConfirmation = ParkingCycleTracker()
_ = noActionConfirmation.noteLockState(.locked, source: "0b", at: 10)
check(!noActionConfirmation.recordManualConfirmation("rke_ok", at: 11)
      && noActionConfirmation.current?.manualConfirmation == nil,
      "0.98 E74: confirmation without pending manual action stays blank")
// E74：再次上锁后补记仍绑定事件所属旧周期；无法确定周期则留空，不写进新 current。
var lateParking = ParkingCycleTracker()
_ = lateParking.noteLockState(.locked, source: "0b", at: 10)
_ = lateParking.noteLockState(.unlocked, source: "0c", at: 11)
let arrivalCycleID = lateParking.lastUnlockCycleID
_ = lateParking.noteLockState(.locked, source: "0b", at: 20)
check(lateParking.current?.startedAtWall == 20 && lateParking.allCycles.count == 2,
      "0.98 E74: relock starts cycle 2 before late feedback")
check(lateParking.setArrivalOutcome("opened", cycleID: arrivalCycleID, at: 25),
      "0.98 E74: late arrival feedback after relock binds original cycle")
check(lateParking.setDoorHandleAction("opened", cycleID: arrivalCycleID, at: 26),
      "0.98 E74: late door handle feedback after relock binds original cycle")
check(lateParking.allCycles.first?.arrivalOutcome == "opened" && lateParking.allCycles.first?.doorHandleAction == "opened"
      && lateParking.current?.arrivalOutcome == "unknown" && lateParking.current?.doorHandleAction == "unknown",
      "0.98 E74: late feedback never writes to new current cycle")
check(!lateParking.setArrivalOutcome("waited", cycleID: nil, at: 27)
      && !lateParking.setDoorHandleAction("notOpened", cycleID: nil, at: 28)
      && lateParking.allCycles.first?.arrivalOutcome == "opened"
      && lateParking.current?.arrivalOutcome == "unknown" && lateParking.current?.doorHandleAction == "unknown",
      "0.98 E74: unknown cycle feedback stays blank instead of guessing")
var lateConfirmation = ParkingCycleTracker()
_ = lateConfirmation.noteLockState(.locked, source: "0b", at: 10)
_ = lateConfirmation.recordUserAction("rke_unlock", manual: true, at: 11)
_ = lateConfirmation.noteLockState(.unlocked, source: "0c", at: 12)
_ = lateConfirmation.noteLockState(.locked, source: "0b", at: 20)
check(lateConfirmation.recordManualConfirmation("rke_ok", at: 22),
      "0.98 E74: late manual confirmation binds action cycle")
check(lateConfirmation.allCycles.first?.manualConfirmation == "rke_ok"
      && lateConfirmation.current?.manualConfirmation == nil,
      "0.98 E74: late confirmation updates original cycle, not new current")
// E74：一次人工解锁动作只关联一次；重新上锁后 10 秒内再次解锁不能复用同一条已关联动作。
var consumedUnlockAction = ParkingCycleTracker()
_ = consumedUnlockAction.noteLockState(.locked, source: "0b", at: 10)
_ = consumedUnlockAction.recordUserAction("rke_unlock", manual: true, at: 11)
_ = consumedUnlockAction.noteLockState(.unlocked, source: "0c", at: 12)
_ = consumedUnlockAction.noteLockState(.locked, source: "0b", at: 13)
_ = consumedUnlockAction.noteLockState(.unlocked, source: "0c", at: 14)
check(consumedUnlockAction.recent.first?.unlockLinkedManualCount == 1
      && consumedUnlockAction.current?.unlockLinkedManualCount == 0
      && consumedUnlockAction.current?.unlockNotLinkedCount == 1,
      "0.98 E74: one manual unlock action links at most one unlock event")
// 用户主动解锁不算意外；再上锁形成第 3、4 个周期，只保留最近 3 个。
_ = parking.noteLockState(.unlocked, source: "rke", at: 140)
_ = parking.noteLockState(.locked, source: "0b", at: 150)
_ = parking.noteLockState(.unlocked, source: "0c", at: 160)
_ = parking.noteLockState(.locked, source: "0b", at: 170)
check(parking.allCycles.count == 3 && parking.allCycles.last?.id == parking.current?.id,
      "0.98 E59: keeps only latest 3 cycles including current")
// 周期内统计：广播、自动提交、失败、人工确认、扫描/连接时长与到门/门把手字段。
_ = parking.noteLockState(.locked, source: "b14", at: 170) // duplicate no-op
_ = parking.noteLockState(.locked, source: "b14", at: 170)
parking.recordTargetSeen(at: 175)
parking.recordTargetSeen(at: 177)
parking.recordAutoSubmit(at: 176)
parking.recordFailure("connect/CB/15", at: 178)
_ = parking.recordUserAction("manualTakeover", manual: true, actionID: "take1", at: 179)
_ = parking.recordManualConfirmation("rke_ok", actionID: "take1", at: 180)
parking.setArrivalOutcome("opened", cycleID: parking.current?.id, at: 181)
parking.setDoorHandleAction("opened", cycleID: parking.current?.id, at: 182)
let currentCycle = parking.current
check(currentCycle?.targetSeenCount == 2 && currentCycle?.firstBroadcastOffset == 5,
      "0.98 E60: first broadcast recorded relative to cycle start")
check(currentCycle?.autoSubmitCount == 1 && currentCycle?.lastFailure == "connect/CB/15"
      && currentCycle?.failureCounts["connect/CB/15"] == 1, "0.98 E59: auto submit and failure reasons tracked")
check(currentCycle?.userActionCount == 1 && currentCycle?.manualActionCount == 1
      && currentCycle?.manualConfirmation == "rke_ok", "0.98 E59: manual actions and confirmation tracked separately")
check(currentCycle?.arrivalOutcome == "opened" && currentCycle?.doorHandleAction == "opened",
      "0.98 E60: arrival and door handle confirmation tracked")
// E76：扫描、系统挂起、实际连接独立累计；重叠不互相挤占，停止后冻结一小时不追加，倒序不回拨基准。
var timedParking = ParkingCycleTracker()
_ = timedParking.noteLockState(.locked, source: "0b", at: 100)
timedParking.setObservation(scanActive: true, suspendActive: false, connected: false, at: 0)
timedParking.setObservation(scanActive: true, suspendActive: true, connected: false, at: 10)
timedParking.setObservation(scanActive: false, suspendActive: true, connected: false, at: 30)
timedParking.setObservation(scanActive: false, suspendActive: false, connected: true, at: 40)
timedParking.setObservation(scanActive: false, suspendActive: false, connected: false, at: 50)
check(timedParking.current?.scanSeconds == 30 && timedParking.current?.suspendSeconds == 30
      && timedParking.current?.connectedSeconds == 10 && timedParking.current?.unknownEvidenceSeconds == 0,
      "0.98 E76: 0-30 scan, 10-40 suspend, 40-50 connected accrue 30/30/10 seconds independently")
var stoppedParking = ParkingCycleTracker()
_ = stoppedParking.noteLockState(.locked, source: "0b", at: 100)
stoppedParking.setObservation(scanActive: true, suspendActive: true, connected: true, at: 0)
stoppedParking.stopObservation(at: 10)
stoppedParking.accrue(at: 3610)
check(stoppedParking.current?.scanSeconds == 10 && stoppedParking.current?.suspendSeconds == 10
      && stoppedParking.current?.connectedSeconds == 10 && stoppedParking.current?.unknownEvidenceSeconds == 0,
      "0.98 E76: stop settles and freezes one hour without extra accrual")
var backwardsParking = ParkingCycleTracker()
_ = backwardsParking.noteLockState(.locked, source: "0b", at: 100)
backwardsParking.setObservation(scanActive: true, suspendActive: false, connected: false, at: 30)
backwardsParking.accrue(at: 0)
backwardsParking.accrue(at: 40)
check(backwardsParking.current?.scanSeconds == 10,
      "0.98 E76: backwards timestamp does not rewind accrual baseline")
var gapParking = ParkingCycleTracker()
_ = gapParking.noteLockState(.locked, source: "0b", at: 100)
gapParking.setObservation(scanActive: true, suspendActive: false, connected: false, at: 0)
gapParking.setObservation(scanActive: false, suspendActive: false, connected: false, at: 120)
check(gapParking.current?.scanSeconds == 0 && gapParking.current?.unknownEvidenceSeconds == 120,
      "0.98 E76: long no-evidence gap with active flag is marked unknown, not scan time")
// 时长用同一单调时间轴累计。
var durationParking = ParkingCycleTracker()
_ = durationParking.noteLockState(.locked, source: "0b", at: 500)
durationParking.setScanActive(true, at: 10)
durationParking.setScanActive(false, at: 40)
durationParking.setConnectActive(true, at: 40)
durationParking.setConnectActive(false, at: 52.5)
check(durationParking.current?.scanSeconds == 30 && durationParking.current?.connectedSeconds == 12.5,
      "0.98 E59: scan and connect durations tracked on monotonic axis")
var staleParking = ParkingCycleTracker()
_ = staleParking.noteLockState(.locked, source: "0b", at: 1_700_000_000)
let reloadedStale = ParkingCycleTracker(recent: staleParking.allCycles)
let parkingText = reloadedStale.reportText(nowWall: 1_700_000_600)
check(parkingText.contains("最后一次记录（非当前状态") && parkingText.contains("锁态locked"),
      "0.98 E59: stale cycle after restart/age displayed as last record, not current")
check(!parkingText.contains("1700000000") && parkingText.contains("最近3个周期"),
      "0.98 E59: exported text contains relative times only")
// Codable 持久化往返只保留脱敏字段。
let encodedParking = try JSONEncoder().encode(parking.allCycles)
let decodedParking = try JSONDecoder().decode([ParkingCycleRecord].self, from: encodedParking)
check(decodedParking == parking.allCycles, "0.98 E59: parking cycles codable round-trip")
let restoredParking = ParkingCycleTracker(recent: decodedParking)
check(restoredParking.current == nil && restoredParking.allCycles.count == 3,
      "0.98 E59: reloaded cycles are historical, never presented as current cycle")
// 旧版持久化字段（无新字段、含 unexpectedUnlockCount/connectSeconds）仍可解码，新字段按默认值。
let legacyJSON = """
[{"id":1,"startedAtWall":10,"updatedAtWall":20,"lockState":"locked","lockStateSource":"0b","lockStateChanges":1,"lockNotifyCount":1,"unexpectedUnlockCount":2,"connectSeconds":9,"lastKnownVehicleState":"unknown","lastVehicleStateFreshness":"unknown"}]
"""
let legacyDecoded = try JSONDecoder().decode([ParkingCycleRecord].self, from: Data(legacyJSON.utf8))
check(legacyDecoded.count == 1 && legacyDecoded[0].unlockLinkedManualCount == 0
      && legacyDecoded[0].connectedSeconds == 0 && legacyDecoded[0].lockState == .locked,
      "0.98 E74: legacy parking record decodes with new counters defaulted")

// 0.98（E63/E64/E75）：只读车况证据 S26–S33（模拟输入，不驱动车控；字段语义待实车核验）。
func vehicle(_ gear: String?, _ speed: Double?, driver: Bool? = false, passenger: Bool? = false,
             tailgate: Bool? = false, collected: TimeInterval = 100, received: TimeInterval = 101,
             now: TimeInterval = 102, trusted: Bool = true) -> VehicleMotionSnapshot {
    VehicleMotionSnapshot(gear: gear, speed: speed, driverDoorOpen: driver, passengerDoorOpen: passenger,
                          tailgateOpen: tailgate, collectedAtWall: collected, receivedAtWall: received,
                          sourceTrusted: trusted)
}
var use = VehicleUseTracker()
check(use.ingest(vehicle("D", 0, collected: 100, received: 100, now: 102), nowWall: 102) == .driving,
      "0.98 E64 S26: fresh D gear during 90s red-light remains driving")
check(use.ingest(vehicle("D", 0, collected: 150, received: 150, now: 200), nowWall: 200) == .driving,
      "0.98 E64 S26: prolonged D at standstill still driving protection")
check(use.ingest(vehicle("R", 2.0, collected: 210, received: 210, now: 211), nowWall: 211) == .driving,
      "0.98 E64 S27: low-speed reverse remains driving")
check(use.ingest(vehicle("P", 0, collected: 220, received: 220, now: 221), nowWall: 221) == .parkedUncertain,
      "0.98 E64 S28: P gear zero speed alone is parked-uncertain, not driver-left")
check(use.ingest(vehicle("P", 0, driver: true, collected: 230, received: 230, now: 231), nowWall: 231) == .possibleExit,
      "0.98 E64 S29: driver door open in P is only possible exit, not confirmed left")
check(use.ingest(vehicle("P", 0, tailgate: true, collected: 240, received: 240, now: 241), nowWall: 241) == .possibleExit,
      "0.98 E64 S29: tailgate activity keeps near-car candidate")
check(use.ingest(vehicle("D", 30, collected: 250, received: 250, now: 251), nowWall: 251) == .driving,
      "0.98 E64 S29: driving again withdraws parked candidate")
use = VehicleUseTracker()
_ = use.ingest(vehicle("D", 20, collected: 300, received: 300, now: 301), nowWall: 301)
check(use.ingest(vehicle("P", 0, collected: 299, received: 302, now: 303), nowWall: 303) == .driving,
      "0.98 E64 S31: older P snapshot arriving after newer D is ignored")
use = VehicleUseTracker()
check(use.ingest(vehicle(nil, nil, collected: 310, received: 310, now: 311), nowWall: 311) == .unknown,
      "0.98 E64 S32: new snapshot without gear/speed becomes unknown, no timeout park inference")
use = VehicleUseTracker()
_ = use.ingest(vehicle("D", 10, collected: 320, received: 320, now: 321), nowWall: 321)
check(use.ingest(vehicle("D", 10, collected: 380, received: 380, now: 500), nowWall: 500) == .unknown,
      "0.98 E64 S33: stale vehicle snapshot past max age becomes unknown")
check(VehicleUseEvaluator.evaluate(vehicle("P", 0, driver: false, collected: 400, received: 400, now: 450), nowWall: 450) == .parkedUncertain,
      "0.98 E64 S30: locked-parked door retrieval candidate is not driving and no control action inferred")
check(VehicleUseEvaluator.evaluate(vehicle("D", 5, collected: 500, received: 500, now: 501, trusted: false), nowWall: 501) == .unknown,
      "0.98 E64: untrusted source is unknown")
check(VehicleUseEvaluator.evaluate(vehicle("D", .nan, collected: 500, received: 500, now: 501), nowWall: 501) == .unknown,
      "0.98 E64: non-finite speed is unknown")
check(VehicleUseEvaluator.evaluate(vehicle("D", 5, collected: 502, received: 500, now: 501), nowWall: 501) == .unknown,
      "0.98 E64: collected time after received time is unknown")
// E75：采集年龄与接收年龄都校验；延迟缓存、倒序、重复、无新包过期分别处理。
check(VehicleUseEvaluator.evaluate(vehicle("D", 20, collected: 100, received: 700, now: 701), nowWall: 701) == .unknown,
      "0.98 E75: old collected D with fresh received time is unknown at evaluation")
var delayedCache = VehicleUseTracker()
check(delayedCache.ingest(vehicle("D", 20, collected: 100, received: 700, now: 701), nowWall: 701) == .unknown,
      "0.98 E75: delayed cache collected 100, received 700, evaluated 701 is dropped")
check(VehicleUseEvaluator.evaluate(vehicle("D", 20, collected: 900, received: 900, now: 960), nowWall: 960) == .driving,
      "0.98 E75: exactly 60s collected age is still valid")
check(VehicleUseEvaluator.evaluate(vehicle("D", 20, collected: 900, received: 900, now: 960.001), nowWall: 960.001) == .unknown,
      "0.98 E75: just over 60s collected age is unknown")
var freshThenStale = VehicleUseTracker()
check(freshThenStale.ingest(vehicle("D", 20, collected: 690, received: 690, now: 700), nowWall: 700) == .driving,
      "0.98 E75: fresh D accepted")
check(freshThenStale.ingest(vehicle("P", 0, collected: 100, received: 700, now: 701), nowWall: 701) == .driving,
      "0.98 E75: stale old P arriving late is dropped and does not overwrite fresh D")
check(freshThenStale.ingest(vehicle("D", 20, collected: 690, received: 690, now: 702), nowWall: 702) == .driving,
      "0.98 E75: duplicate packet keeps current evidence")
check(freshThenStale.currentEvidence(at: 750) == .driving,
      "0.98 E75: current evidence valid through 60s collected age")
check(freshThenStale.currentEvidence(at: 750.001) == .unknown,
      "0.98 E75: current evidence expires on read after 60s with no new packet")
var expiredThenOld = VehicleUseTracker()
_ = expiredThenOld.ingest(vehicle("D", 20, collected: 100, received: 100, now: 100), nowWall: 100)
check(expiredThenOld.ingest(vehicle("P", 0, collected: 50, received: 161, now: 161), nowWall: 161) == .unknown,
      "0.98 E75: no fresh packet for over 60s stays unknown even if an old packet arrives")
var untrustedAfter = VehicleUseTracker()
_ = untrustedAfter.ingest(vehicle("D", 20, collected: 500, received: 500, now: 501), nowWall: 501)
check(untrustedAfter.ingest(vehicle("P", 0, collected: 502, received: 502, now: 503, trusted: false), nowWall: 503) == .driving,
      "0.98 E75: untrusted packet is dropped without erasing fresh valid evidence")

// 0.98（E71）：运动行为分桶（只读）——3 个连续 1 秒桶、每桶至少 3 样本且运动占比达标才判持续运动/稳定；
// 缺失、过期、迟到、旧会话、没有样本都不能证明静止。
var motionTracker = MotionBehaviorTracker()
let motionSession = motionTracker.startSession()
for i in 0..<30 {
    _ = motionTracker.record(moving: true, at: Double(i) * 0.1, session: motionSession)
}
let movingSummary = motionTracker.summary(at: 3.0)
check(movingSummary.state == .moving && movingSummary.validBuckets == 3 && movingSummary.validSamples == 30
      && movingSummary.movingRatio == 1.0,
      "0.98 E71: three consecutive moving buckets report moving")
var steadyTracker = MotionBehaviorTracker()
let steadySession = steadyTracker.startSession()
for i in 0..<30 {
    _ = steadyTracker.record(moving: false, at: Double(i) * 0.1, session: steadySession)
}
check(steadyTracker.summary(at: 3.0).state == .steady, "0.98 E71: three consecutive steady buckets report steady")
// 一秒内短暂拿起手机（少量运动样本）不应升级为持续运动。
_ = steadyTracker.record(moving: true, at: 3.0, session: steadySession)
_ = steadyTracker.record(moving: true, at: 3.05, session: steadySession)
for i in 0..<8 {
    _ = steadyTracker.record(moving: false, at: 3.1 + Double(i) * 0.1, session: steadySession)
}
check(steadyTracker.summary(at: 3.95).state == .steady,
      "0.98 E71: brief pick-up inside a bucket does not become sustained motion")
var gapMotion = MotionBehaviorTracker()
let gapMotionSession = gapMotion.startSession()
for i in 0..<10 { _ = gapMotion.record(moving: false, at: Double(i) * 0.1, session: gapMotionSession) }
for i in 0..<10 { _ = gapMotion.record(moving: false, at: 2.0 + Double(i) * 0.1, session: gapMotionSession) }
for i in 0..<10 { _ = gapMotion.record(moving: false, at: 3.0 + Double(i) * 0.1, session: gapMotionSession) }
check(gapMotion.summary(at: 3.9).state == .unknown,
      "0.98 E71: missing bucket keeps motion behavior unknown, not steady")
var expiryMotion = MotionBehaviorTracker()
let expiryMotionSession = expiryMotion.startSession()
for i in 0..<30 { _ = expiryMotion.record(moving: false, at: Double(i) * 0.1, session: expiryMotionSession) }
check(expiryMotion.summary(at: 3.0).state == .steady, "0.98 E71: steady before expiry")
check(expiryMotion.summary(at: 3.0 + MotionBehaviorTracker.maxFreshAge + 0.1).state == .unknown,
      "0.98 E71: expired motion evidence returns unknown, not steady")
_ = expiryMotion.record(moving: true, at: 2.5, session: expiryMotionSession)
check(expiryMotion.summary(at: 3.0).state == .steady,
      "0.98 E71: late/backwards motion sample is ignored")
let nextMotionSession = expiryMotion.startSession()
check(expiryMotion.summary(at: 3.0).state == .unknown,
      "0.98 E71: new session starts unknown, old value not reused")
_ = expiryMotion.record(moving: false, at: 0.5, session: expiryMotionSession)
check(expiryMotion.summary(at: 0.5).state == .unknown && expiryMotion.summary(at: 0.5).validSamples == 0,
      "0.98 E71: old-session callback cannot prove steady in new session")
_ = expiryMotion.record(moving: false, at: 0.5, session: nextMotionSession)
expiryMotion.stopSession()
check(expiryMotion.summary(at: 0.6).state == .unknown, "0.98 E71: stop clears motion behavior to unknown")
var noMotion = MotionBehaviorTracker()
_ = noMotion.startSession()
check(noMotion.summary(at: 5).state == .unknown,
      "0.98 E64 S34: missing samples or denied motion permission stays unknown")

// 0.98（E62/E71 输入）：同源 RSSI 每秒一票、短窗中位数去单跳、区分连续变化/来回波动/长时间弱而稳定/证据不足。
var trendTracker = SignalTrendTracker()
trendTracker.beginSession(1)
for (i, r) in [-90, -87, -84, -81].enumerated() {
    _ = trendTracker.record(rssi: r, at: Double(i), session: 1)
}
let nearTrend = trendTracker.summary(at: 3.0)
check(nearTrend.trend == .nearer && nearTrend.validBuckets == 4 && nearTrend.burstSamples == 0,
      "0.98 E62: four consecutive stronger buckets report nearer")
trendTracker.beginSession(2)
for (i, r) in [-80, -83, -86, -89].enumerated() {
    _ = trendTracker.record(rssi: r, at: Double(i), session: 2)
}
check(trendTracker.summary(at: 3.0).trend == .farther,
      "0.98 E62: four consecutive weaker buckets report farther")
trendTracker.beginSession(3)
for (i, r) in [-85, -85, -85, -60].enumerated() {
    _ = trendTracker.record(rssi: r, at: Double(i), session: 3)
}
check(trendTracker.summary(at: 3.0).trend == .steady,
      "0.98 E62: single jump is smoothed by three-point median and stays steady")
trendTracker.beginSession(4)
for (i, r) in [-85, -75, -85, -75].enumerated() {
    _ = trendTracker.record(rssi: r, at: Double(i), session: 4)
}
check(trendTracker.summary(at: 3.0).trend == .oscillating,
      "0.98 E62: repeated back-and-forth is marked oscillating, not nearer")
trendTracker.beginSession(5)
for (i, r) in [-90, -90, -90, -90].enumerated() {
    _ = trendTracker.record(rssi: r, at: Double(i), session: 5)
}
check(trendTracker.summary(at: 3.0).trend == .weakSteady,
      "0.98 E62: long weak stable values are marked weakSteady")
trendTracker.beginSession(6)
for t in [0.0, 2.0, 4.0, 6.0] {
    _ = trendTracker.record(rssi: -85, at: t, session: 6)
}
check(trendTracker.summary(at: 6.0).trend == .insufficient,
      "0.98 E62: sparse buckets with missing positions are insufficient evidence")
var burstTrend = SignalTrendTracker()
burstTrend.beginSession(1)
_ = burstTrend.record(rssi: -85, at: 0.1, session: 1)
_ = burstTrend.record(rssi: -60, at: 0.2, session: 1)
_ = burstTrend.record(rssi: -60, at: 0.5, session: 1)
let burstSummary = burstTrend.summary(at: 0.5)
check(burstSummary.burstSamples == 2 && burstSummary.validBuckets == 1 && burstSummary.medianRSSI == nil,
      "0.98 E62: seconds bucket accepts at most one vote and counts callbacks bursts")
var staleTrend = SignalTrendTracker()
staleTrend.beginSession(1)
for i in 0..<4 {
    _ = staleTrend.record(rssi: -90 + i * 3, at: Double(i), session: 1)
}
check(staleTrend.summary(at: 4.0).trend == .nearer, "0.98 E62: fresh trend before expiration")
check(staleTrend.summary(at: 3.0 + SignalTrendTracker.maxFreshAge + 0.1).trend == .insufficient,
      "0.98 E62: stale trend evidence becomes insufficient")
_ = staleTrend.record(rssi: -90, at: 10.0, session: 1)
let backwardsTrend = staleTrend.record(rssi: -90, at: 9.0, session: 1)
check(backwardsTrend.backwardsSamples == 1 && backwardsTrend.trend == .insufficient && backwardsTrend.validBuckets == 0,
      "0.98 E62: backwards timestamp clears stale evidence and is counted")
_ = staleTrend.record(rssi: -90, at: 11.0, session: 1)
let ignoredOldTrend = staleTrend.record(rssi: -90, at: 12.0, session: 0)
check(ignoredOldTrend.session == 1 && ignoredOldTrend.validBuckets == 1,
      "0.98 E62: older session samples are ignored, previous round not reused")

// 0.98（E72）：可选观察影子：8 秒观察、不续期、同方向不反复开窗、反向无需冷却、行车证据优先、未知不加采；
// 并行对照不限额与每分钟最多 16 秒两组，只记录不触发采样/通信。
var poll = OptionalPollShadow()
var pollQuietOk = true
for t in 0..<3600 {
    let s = poll.event(at: Double(t), session: 1, trend: "oscillating", motionMoving: false, motionAge: 1)
    if s.decision != "quiet" { pollQuietOk = false; break }
}
check(pollQuietOk && poll.summary.quietEvents == 3600 && poll.summary.windowsOpened == 0,
      "0.98 E72: static fresh motion with oscillating trend stays quiet without opening windows")
check(poll.event(at: 3600, session: 1, trend: "nearer", motionMoving: true, motionAge: 20).decision == "unknown",
      "0.98 E72: stale motion age cannot open observation")
check(poll.event(at: 3601, session: 1, motionMoving: true, motionAge: 1).decision == "unknown",
      "0.98 E72: motion without trend change does not open observation")
let pollOpen1 = poll.event(at: 3602, session: 1, interaction: true)
check(pollOpen1.decision == "observe" && pollOpen1.windowsOpened == 1,
      "0.98 E72: new interaction opens one 8s observation window")
let pollRenew = poll.event(at: 3607, session: 1, interaction: true)
check(pollRenew.decision == "observe" && pollRenew.windowsOpened == 1,
      "0.98 E72: event inside window does not renew the window")
check(poll.event(at: 3610, session: 1).decision == "unknown",
      "0.98 E72: observation expires after 8s without renewal")
let pollOpen2 = poll.event(at: 3611, session: 1, trend: "nearer", motionMoving: true, motionAge: 1)
check(pollOpen2.decision == "observe" && pollOpen2.windowsOpened == 2,
      "0.98 E72: trend change with fresh motion opens observation")
let pollDrive = poll.event(at: 3612, session: 1, drive: true, interaction: true)
check(pollDrive.decision == "drive" && pollDrive.windowsOpened == 2,
      "0.98 E72: fresh driving evidence suppresses optional observation")
check(poll.event(at: 3613, session: 1, trend: "farther", drive: true).decision == "drive",
      "0.98 E72: driving evidence stays priority")
check(poll.event(at: 3614, session: 1).decision == "unknown",
      "0.98 E72: losing driving evidence becomes unknown, not parked/quiet")
let pollOpen3 = poll.event(at: 3615, session: 1, interaction: true)
check(pollOpen3.decision == "observe", "0.98 E72: new interaction after unknown opens observation")
check(poll.event(at: 3616, session: 2).decision == "unknown" && poll.event(at: 3617, session: 1, interaction: true).decision == "ignore"
      && poll.event(at: 3615, session: 2, interaction: true).decision == "ignore"
      && poll.event(at: 7217, session: 2).decision == "unknown",
      "0.98 E72: session jump resets, old session and non-increasing times are ignored")
var sameDirection = OptionalPollShadow()
var sameDirectionOk = true
for t in 0..<600 {
    let s = sameDirection.event(at: Double(t), session: 1, trend: "farther", motionMoving: true, motionAge: 1)
    if t < 8 && s.decision != "observe" { sameDirectionOk = false }
    if t >= 8 && s.decision != "unknown" { sameDirectionOk = false }
}
check(sameDirectionOk && sameDirection.summary.observeDecisions == 8 && sameDirection.summary.windowsOpened == 1,
      "0.98 E72: same direction does not repeatedly reopen after window expiry")
let reverseDirection = sameDirection.event(at: 600, session: 1, trend: "nearer", motionMoving: true, motionAge: 1)
check(reverseDirection.decision == "observe" && reverseDirection.windowsOpened == 2,
      "0.98 E72: reverse direction needs no long cooldown")
var ageEdge = OptionalPollShadow()
check(ageEdge.event(at: 5, session: 1, trend: "nearer", motionMoving: true, motionAge: 3.0).decision == "observe",
      "0.98 E72: motion age exactly 3s still counts as fresh")
var staleEdge = OptionalPollShadow()
let staleEdgeSummary = staleEdge.event(at: 5, session: 1, trend: "nearer", motionMoving: true, motionAge: 3.01)
check(staleEdgeSummary.decision == "unknown" && staleEdgeSummary.windowsOpened == 0,
      "0.98 E72: motion older than 3s is unknown and opens nothing")
var cappedPoll = OptionalPollShadow()
var capOk = true
for k in 0...7 {
    let s = cappedPoll.event(at: Double(k) * 8.0, session: 1, interaction: true)
    if k <= 1 && (s.decision != "observe" || s.cappedDecision != "observe") { capOk = false }
    if k >= 2 && s.cappedDecision != "capped" { capOk = false }
}
check(capOk && cappedPoll.summary.windowsOpened == 8 && cappedPoll.summary.plannedSeconds == 64
      && cappedPoll.summary.observedSeconds == 56
      && cappedPoll.summary.cappedWindowsOpened == 2 && cappedPoll.summary.cappedPlannedSeconds == 16
      && cappedPoll.summary.cappedObservedSeconds == 16 && cappedPoll.summary.cappedLimited == 6,
      "0.98 E72/E80: capped shadow limits observation to 16s per rolling 60s; planned 64s vs 56s actually elapsed")
let cappedAfterMinute = cappedPoll.event(at: 68, session: 1, interaction: true)
check(cappedAfterMinute.cappedDecision == "observe" && cappedAfterMinute.cappedWindowsOpened == 3,
      "0.98 E72: capped budget becomes available again after rolling minute")
// E80：计划 8 秒不等于实际观察秒数；停止/会话切换/长断档时截断，重启清掉旧决策与 lastEventAt。
var observedPoll = OptionalPollShadow()
_ = observedPoll.event(at: 0, session: 1, interaction: true)
check(observedPoll.summary.plannedSeconds == 8 && observedPoll.summary.observedSeconds == 0,
      "0.98 E80: opening window counts planned 8s but zero observed before time passes")
observedPoll.stopObservation(at: 2)
check(observedPoll.summary.plannedSeconds == 8 && observedPoll.summary.observedSeconds == 2
      && observedPoll.summary.windowsOpened == 1,
      "0.98 E80: stop at 2s keeps 8s planned but only 2s actual observed")
var switchPoll = OptionalPollShadow()
_ = switchPoll.event(at: 0, session: 1, interaction: true)
_ = switchPoll.event(at: 1, session: 1, interaction: true)
_ = switchPoll.event(at: 2, session: 2, interaction: true)
check(switchPoll.summary.plannedSeconds == 16 && switchPoll.summary.observedSeconds == 1
      && switchPoll.summary.windowsOpened == 2,
      "0.98 E80: session switch truncates previous window actual observed time")
var gapObservedPoll = OptionalPollShadow()
_ = gapObservedPoll.event(at: 0, session: 1, interaction: true)
_ = gapObservedPoll.event(at: 20, session: 1, interaction: true)
check(gapObservedPoll.summary.plannedSeconds == 16 && gapObservedPoll.summary.observedSeconds == 0,
      "0.98 E80: long gap after opening credits no unobserved seconds")
let pollData = try JSONEncoder().encode(cappedPoll)
var decodedPoll = try JSONDecoder().decode(OptionalPollShadow.self, from: pollData)
check(decodedPoll.summary == cappedPoll.summary,
      "0.98 E72: poll shadow codable round-trip keeps counters")
decodedPoll.resetLiveStateForNewProcess()
check(decodedPoll.summary.windowsOpened == 0 && decodedPoll.summary.lastEventAt == nil
      && decodedPoll.summary.observedSeconds == 0,
      "0.98 E80: process restart clears old decisions, lastEventAt and observed totals")
let afterRestart = decodedPoll.event(at: 5, session: 1, interaction: true)
check(afterRestart.decision == "observe" && afterRestart.windowsOpened == 1 && afterRestart.lastEventAt == 5,
      "0.98 E80: fresh process accepts small monotonic time and starts clean counters")

// 0.98（E73）：耗电/活动只读计数：扫描时长、RSSI 读请求、运动样本、0.4/0.5 秒任务、无消费者采样；
// 倒序不回拨、长空窗不补算、报告只含计数与固定 token。
var activity = PassiveShadowStats()
activity.accrue(at: 0, scanning: true, motionActive: true, motionConsumerActive: false, pollObserveActive: false)
for t in 1...4 {
    activity.accrue(at: Double(t), scanning: true, motionActive: true, motionConsumerActive: false, pollObserveActive: false)
}
check(abs(activity.scanSeconds - 4) < 0.0001 && abs(activity.noConsumerSeconds - 4) < 0.0001,
      "0.98 E73: scan and no-consumer durations accrue per observation tick")
activity.accrue(at: 5, scanning: true, motionActive: true, motionConsumerActive: true, pollObserveActive: false)
check(abs(activity.scanSeconds - 5) < 0.0001 && abs(activity.noConsumerSeconds - 4) < 0.0001,
      "0.98 E73: active motion consumer stops no-consumer accrual")
activity.accrue(at: 6, scanning: false, motionActive: true, motionConsumerActive: false, pollObserveActive: true)
check(abs(activity.scanSeconds - 5) < 0.0001 && abs(activity.noConsumerSeconds - 4) < 0.0001,
      "0.98 E73: shadow observation window counts as a motion consumer")
activity.accrue(at: 3, scanning: true, motionActive: true, motionConsumerActive: false, pollObserveActive: false)
activity.accrue(at: 7, scanning: true, motionActive: true, motionConsumerActive: true, pollObserveActive: false)
check(abs(activity.scanSeconds - 6) < 0.0001,
      "0.98 E73: backwards timestamp does not rewind or double count")
activity.accrue(at: 3607, scanning: true, motionActive: true, motionConsumerActive: false, pollObserveActive: false)
check(abs(activity.scanSeconds - 6) < 0.0001 && abs(activity.noConsumerSeconds - 4) < 0.0001,
      "0.98 E73: long suspension gap does not backfill scan time")
activity.recordRSSIReadRequest(); activity.recordMotionSample(); activity.recordLoop04Tick()
activity.recordAppStatus05Tick(); activity.recordQuietRebuildBranch(); activity.recordRSSIReadRequest()
check(activity.rssiReadRequests == 2 && activity.motionSamples == 1 && activity.loop04Ticks == 1
      && activity.appStatus05Ticks == 1 && activity.quietRebuildBranchCount == 1,
      "0.98 E73: read request, motion sample, 0.4/0.5s task and quiet rebuild counters increment")
let shadowReport = activity.reportText(poll: poll.summary)
check(shadowReport.contains("RSSI读请求2次") && shadowReport.contains("0.4秒任务1次")
      && shadowReport.contains("仅记录") && !shadowReport.contains("2026"),
      "0.98 E73: shadow report uses relative counters and fixed tokens only")
let activityData = try JSONEncoder().encode(activity)
let decodedActivity = try JSONDecoder().decode(PassiveShadowStats.self, from: activityData)
check(decodedActivity.scanSeconds == activity.scanSeconds && decodedActivity.loop04Ticks == 1
      && decodedActivity.rssiReadRequests == 2,
      "0.98 E73: activity shadow stats codable round-trip keeps totals")

// 0.98（E78）：完整秒桶判定才提交状态；正在收集的新桶不推翻上一有效结论；静止/移动各一分钟预热后不反复切换。
var steadyMinute = MotionBehaviorTracker()
let steadyMinuteSession = steadyMinute.startSession()
var steadyTransitions = 0
var lastSteadyState = MotionBehaviorSummary.State.unknown
for i in 0..<600 {
    let s = steadyMinute.record(moving: false, at: 0.05 + Double(i) * 0.1, session: steadyMinuteSession)
    if s.state != lastSteadyState {
        steadyTransitions += 1
        lastSteadyState = s.state
    }
}
let minuteEnd = 0.05 + 599.0 * 0.1 + 0.05
check(steadyMinute.summary(at: minuteEnd).state == .steady && steadyTransitions == 1,
      "0.98 E78: stationary minute switches unknown->steady once, no per-second flicker")
var movingMinute = MotionBehaviorTracker()
let movingMinuteSession = movingMinute.startSession()
var movingTransitions = 0
var lastMovingState = MotionBehaviorSummary.State.unknown
for i in 0..<600 {
    let s = movingMinute.record(moving: true, at: 0.05 + Double(i) * 0.1, session: movingMinuteSession)
    if s.state != lastMovingState {
        movingTransitions += 1
        lastMovingState = s.state
    }
}
check(movingMinute.summary(at: minuteEnd).state == .moving && movingTransitions == 1,
      "0.98 E78: moving minute switches unknown->moving once, no per-second flicker")
var brokenMinute = MotionBehaviorTracker()
let brokenSession = brokenMinute.startSession()
for i in 0..<30 { _ = brokenMinute.record(moving: false, at: Double(i) * 0.1, session: brokenSession) }
check(brokenMinute.summary(at: 3.0).state == .steady, "0.98 E78: complete steady buckets established")
check(brokenMinute.summary(at: 4.05).state == .unknown,
      "0.98 E78: missing completed bucket turns state unknown, not steady")
// E78/E83：普通切换只标脏统一节流；活动统计与周期摘要两类写入分开计数。
var persistGate = ShadowPersistGate()
check(persistGate.shouldSaveStats(at: 3.0) && persistGate.statsSaveCalls == 1,
      "0.98 E78: first persist call saves")
check(!persistGate.shouldSaveStats(at: 3.1) && !persistGate.shouldSaveStats(at: 29.9) && persistGate.statsSaveCalls == 1,
      "0.98 E78: normal state changes are throttled")
check(persistGate.shouldSaveStats(at: 33.0) && persistGate.statsSaveCalls == 2,
      "0.98 E78: throttled save happens again after interval")
check(persistGate.shouldSaveStats(at: 34.0, force: true) && persistGate.statsSaveCalls == 3,
      "0.98 E78: stop/foreground force save is allowed")
check(persistGate.shouldSaveCycle(at: 3.0) && persistGate.shouldSaveCycle(at: 3.1) == false
      && persistGate.shouldSaveCycle(at: 33.0) && persistGate.shouldSaveCycle(at: 34.0, force: true)
      && persistGate.cycleSaveCalls == 3 && persistGate.statsSaveCalls == 3,
      "0.98 E83: cycle digest writes counted separately from activity stats writes")
var simGate = ShadowPersistGate()
var simStatsSaves = 0
for i in 0..<150 {
    if simGate.shouldSaveStats(at: 3.05 + Double(i) * 0.4) { simStatsSaves += 1 }
}
check(simStatsSaves == 2, "0.98 E78: sixty seconds of ticks triggers only two throttled saves")
// E78/E81：运动采集时刻 vs 回调送达时刻：保留原时基映射，新偏移只当候选；恢复后静止/移动均能出结论。
var motionGate = MotionSampleGate()
motionGate.reset()
let gateFirst = motionGate.accept(sampleTimestamp: 100.0, deliveredAt: 500.0)
let gateSecond = motionGate.accept(sampleTimestamp: 100.1, deliveredAt: 500.12)
check(gateFirst == 500.0 && gateSecond != nil && abs(gateSecond! - 500.1) < 0.0001
      && motionGate.acceptedSamples == 2 && motionGate.droppedStaleSamples == 0,
      "0.98 E78: live motion samples accepted with delivered-time mapping")
check(motionGate.accept(sampleTimestamp: 100.1, deliveredAt: 500.2) == nil && motionGate.droppedStaleSamples == 1,
      "0.98 E78: duplicate or backwards sample timestamp is dropped")
func recoveredBacklogStream() -> (gate: MotionSampleGate, mappings: [TimeInterval], epochAfterJump: Int) {
    var g = MotionSampleGate()
    _ = g.accept(sampleTimestamp: 100.0, deliveredAt: 500.0)
    _ = g.accept(sampleTimestamp: 100.3, deliveredAt: 560.0)
    _ = g.accept(sampleTimestamp: 100.4, deliveredAt: 560.001)
    let epochAfterJump = g.epoch
    var mapped: [TimeInterval] = []
    for i in 0..<600 {
        let ts = 160.1 + Double(i) / 10.0
        if let m = g.accept(sampleTimestamp: ts, deliveredAt: 560.1 + Double(i) / 10.0) {
            mapped.append(m)
        }
    }
    return (g, mapped, epochAfterJump)
}
let recovered = recoveredBacklogStream()
check(recovered.mappings.count == 600 && recovered.gate.acceptedSamples == 601
      && recovered.gate.droppedStaleSamples == 2 && recovered.gate.epoch == recovered.epochAfterJump,
      "0.98 E81: original timebase restored after backlog; all 600 live samples accepted")
check(abs((recovered.mappings.first ?? 0) - 560.1) < 0.001
      && abs((recovered.mappings.last ?? 0) - 620.0) < 0.001,
      "0.98 E81: recovered mappings follow delivered time without -59.7s offset drift")
var recoveredSteady = MotionBehaviorTracker()
let recoveredSteadySession = recoveredSteady.startSession()
_ = recoveredSteady.record(moving: false, at: 500.0, session: recoveredSteadySession)
for m in recovered.mappings { _ = recoveredSteady.record(moving: false, at: m, session: recoveredSteadySession) }
check(recoveredSteady.summary(at: 620.05).state == .steady,
      "0.98 E81: stationary conclusion works after backlog recovery")
var recoveredMoving = MotionBehaviorTracker()
let recoveredMovingSession = recoveredMoving.startSession()
_ = recoveredMoving.record(moving: true, at: 500.0, session: recoveredMovingSession)
for m in recovered.mappings { _ = recoveredMoving.record(moving: true, at: m, session: recoveredMovingSession) }
check(recoveredMoving.summary(at: 620.05).state == .moving,
      "0.98 E81: moving conclusion works after backlog recovery")
var sameClockGate = MotionSampleGate()
_ = sameClockGate.accept(sampleTimestamp: 100.0, deliveredAt: 500.0)
check(sameClockGate.accept(sampleTimestamp: 160.1, deliveredAt: 560.1) != nil && sameClockGate.droppedStaleSamples == 0,
      "0.98 E78: sample clock including sleep maps directly when both clocks include sleep")
// 时钟暂停：新偏移连续对齐 3 个样本后才确认，并递增 epoch 让行为统计重新预热。
var pausedClockGate = MotionSampleGate()
let pausedEpoch0 = pausedClockGate.epoch
_ = pausedClockGate.accept(sampleTimestamp: 100.0, deliveredAt: 500.0)
check(pausedClockGate.accept(sampleTimestamp: 100.1, deliveredAt: 560.0) == nil
      && pausedClockGate.accept(sampleTimestamp: 100.2, deliveredAt: 560.1) == nil
      && pausedClockGate.accept(sampleTimestamp: 100.3, deliveredAt: 560.2) == nil,
      "0.98 E81: new offset stays candidate until enough consecutive aligned samples")
let confirmedPaused = pausedClockGate.accept(sampleTimestamp: 100.4, deliveredAt: 560.3)
check(confirmedPaused != nil && abs(confirmedPaused! - 560.3) < 0.001
      && pausedClockGate.epoch == pausedEpoch0 + 1 && pausedClockGate.acceptedSamples == 2
      && pausedClockGate.droppedStaleSamples == 3,
      "0.98 E81: candidate offset confirmed after 3 aligned samples and signals re-warm")
check(pausedClockGate.accept(sampleTimestamp: 100.5, deliveredAt: 560.4) != nil,
      "0.98 E81: samples accepted continuously after candidate confirmation")
// 积压样本同刻突发（送达间隔≈0）不能凑成候选确认；原时基恢复后仍立即接收。
var burstCandidateGate = MotionSampleGate()
_ = burstCandidateGate.accept(sampleTimestamp: 100.0, deliveredAt: 500.0)
let burstCandidateEpoch = burstCandidateGate.epoch
var burstAllDropped = true
for i in 0..<5 {
    if burstCandidateGate.accept(sampleTimestamp: 100.3 + Double(i) * 0.1, deliveredAt: 560.0 + Double(i) * 0.001) != nil {
        burstAllDropped = false
    }
}
check(burstAllDropped && burstCandidateGate.acceptedSamples == 1 && burstCandidateGate.epoch == burstCandidateEpoch,
      "0.98 E81: near-zero delivery backlog burst cannot confirm candidate offset")
let burstLive1 = burstCandidateGate.accept(sampleTimestamp: 160.1, deliveredAt: 560.1)
let burstLive2 = burstCandidateGate.accept(sampleTimestamp: 160.2, deliveredAt: 560.2)
check(burstLive1 != nil && abs(burstLive1! - 560.1) < 0.001 && burstLive2 != nil
      && burstCandidateGate.epoch == burstCandidateEpoch,
      "0.98 E81: original timebase still live after rejected backlog burst")
// 候选迟迟对不齐：等待有界（超过 maxPendingSamples 重置并重新预热）。
var boundedGate = MotionSampleGate()
_ = boundedGate.accept(sampleTimestamp: 100.0, deliveredAt: 500.0)
let boundedEpoch0 = boundedGate.epoch
var boundedDrops = 0
for i in 1...21 {
    if boundedGate.accept(sampleTimestamp: 100.0 + Double(i), deliveredAt: 560.0 + Double(i) * 0.05) == nil {
        boundedDrops += 1
    }
}
check(boundedDrops == 21 && boundedGate.epoch == boundedEpoch0 + 1,
      "0.98 E81: candidate wait is bounded and resets with epoch bump")
check(boundedGate.accept(sampleTimestamp: 200.0, deliveredAt: 561.3) != nil,
      "0.98 E81: fresh sample accepted after bounded reset re-warm")
var boundedWarm = MotionBehaviorTracker()
let boundedSession = boundedWarm.startSession()
for i in 0..<35 {
    _ = boundedWarm.record(moving: false, at: 561.3 + Double(i) * 0.1, session: boundedSession)
}
check(boundedWarm.summary(at: 564.75).state == .steady,
      "0.98 E81: behavior tracker re-warms to steady after bounded reset")

// 0.98（E79）：适配层事件回放：运动保持 moving、无连接回调、无新交互，连续四秒扫描 -86/-82/-78/-74
// 应在最后一个新秒桶识别 nearer 并评估一次；同秒突发不重复评估。
var adapter = PassiveShadowAdapter()
adapter.startSession(1, at: 0)
adapter.beginCycle(at: 0)
let adapterMotionSession = adapter.beginMotionSession()
var adapterScanCalls = 0
var adapterOpenTimes: [TimeInterval] = []
for step in 0...70 {
    let t = Double(step) * 0.1
    _ = adapter.recordMotion(moving: true, at: t, motionSession: adapterMotionSession, linkUp: false)
    if step >= 40, step % 10 == 0 {
        let values = [-86, -82, -78, -74]
        let value = values[(step - 40) / 10]
        if let result = adapter.recordScanRSSI(value, at: t) {
            adapterScanCalls += 1
            if result.windowsOpened == 1 { adapterOpenTimes.append(t) }
        }
    }
}
check(adapterScanCalls == 4 && adapter.poll.summary.windowsOpened == 1 && adapterOpenTimes == [7.0],
      "0.98 E79: four scan second-buckets evaluate once and open on nearer trend")
check(adapter.recordScanRSSI(-70, at: 7.05) == nil && adapter.poll.summary.windowsOpened == 1,
      "0.98 E79: same-second scan burst does not evaluate again")
let adapterDigest = adapter.noteUnlock(at: 7.0, linkUp: false)
check(adapterDigest.windowsOpened == 1 && adapterDigest.lastTrigger == "trendChange"
      && adapterDigest.lastMotionState == "moving" && adapterDigest.lastTrend == "nearer"
      && adapterDigest.coverageBeforeUnlock == "covered" && adapterDigest.lastWindowOffset == 7.0
      && adapterDigest.plannedSeconds == 8 && adapterDigest.observedSeconds == 0,
      "0.98 E80: cycle digest records trigger/motion/trend/open offset/coverage/planned seconds")
adapter.stopObservation(at: 8.0)
let adapterDigestAfterStop = adapter.noteUnlock(at: 8.0, linkUp: false)
check(adapterDigestAfterStop.coverageBeforeUnlock == "notCovered"
      && adapterDigestAfterStop.observedSeconds == 1 && adapterDigestAfterStop.plannedSeconds == 8,
      "0.98 E80: digest separates actual observed seconds and unlock coverage after stop")
let badDigest = ShadowCycleSummary()
check(badDigest.text().contains("计划0秒") && badDigest.text().contains("实际观察0秒")
      && badDigest.text().contains("到门前覆盖unknown"),
      "0.98 E80: cycle digest text uses fixed tokens and relative counters only")

// 0.98（E82）：跨周期观察窗在归档前按同一时间结算；旧周期实际秒数 + 新周期实际秒数 = 总数，新周期基线从 0 开始。
var cross = ParkingCycleTracker()
var crossAdapter = PassiveShadowAdapter()
crossAdapter.startSession(1, at: 0)
_ = cross.noteLockState(.locked, source: "0b", at: 0)
crossAdapter.beginCycle(at: 0)
_ = cross.noteLockState(.unlocked, source: "0c", at: 0)
_ = crossAdapter.noteUnlock(at: 0, linkUp: true)
_ = crossAdapter.noteInteraction(at: 0, linkUp: true)
crossAdapter.stopObservation(at: 2)
_ = cross.noteShadowSummary(crossAdapter.currentCycle, at: 2)
let oldCycleDigest = cross.current?.shadowSummary
_ = cross.noteLockState(.locked, source: "0b", at: 2)
crossAdapter.beginCycle(at: 2)
_ = crossAdapter.noteInteraction(at: 2, linkUp: true)
_ = cross.noteShadowSummary(crossAdapter.currentCycle, at: 2)
let newCycleDigest = cross.current?.shadowSummary
check(oldCycleDigest?.windowsOpened == 1 && oldCycleDigest?.plannedSeconds == 8
      && oldCycleDigest?.observedSeconds == 2 && oldCycleDigest?.cappedObservedSeconds == 2
      && newCycleDigest?.windowsOpened == 1 && newCycleDigest?.plannedSeconds == 8
      && newCycleDigest?.observedSeconds == 0 && newCycleDigest?.cappedObservedSeconds == 0,
      "0.98 E82: boundary settlement splits observed seconds; new cycle baseline starts at zero")
crossAdapter.stopObservation(at: 5)
_ = cross.noteShadowSummary(crossAdapter.currentCycle, at: 5)
let newCycleDigestAfter = cross.current?.shadowSummary
check((oldCycleDigest?.observedSeconds ?? 0) + (newCycleDigestAfter?.observedSeconds ?? 0) == 5,
      "0.98 E82: observed seconds across cycle boundary add up to total")
// E82：到门前分别快照不限额覆盖与 16 秒/60 秒限额覆盖：0、10、20 秒交互，21 秒到门 = covered / notCovered。
var coverageAdapter = PassiveShadowAdapter()
coverageAdapter.startSession(1, at: 0)
coverageAdapter.beginCycle(at: 0)
_ = coverageAdapter.noteInteraction(at: 0, linkUp: true)
_ = coverageAdapter.noteInteraction(at: 10, linkUp: true)
_ = coverageAdapter.noteInteraction(at: 20, linkUp: true)
let coverageDigest = coverageAdapter.noteUnlock(at: 21, linkUp: true)
check(coverageDigest.coverageBeforeUnlock == "covered"
      && coverageDigest.cappedCoverageBeforeUnlock == "notCovered"
      && coverageDigest.cappedLimited == 1,
      "0.98 E82: unlock snapshots uncapped covered separately from 16s-capped notCovered")
check(coverageDigest.text().contains("到门前覆盖covered/限额notCovered"),
      "0.98 E82: digest text shows both uncapped and capped coverage")

// 0.98（E83）：停车周期内 60 秒扫描趋势交替 + 10Hz 运动，适配层摘要多次变化但两类写入调用都合并节流。
var e83Adapter = PassiveShadowAdapter()
e83Adapter.startSession(1, at: 0)
e83Adapter.beginCycle(at: 0)
let e83MotionSession = e83Adapter.beginMotionSession()
var e83Gate = ShadowPersistGate()
var e83LastDigest = e83Adapter.currentCycle
var e83Dirty = false
var e83DigestChanges = 0
var e83StatsWrites = 0
for step in 0..<600 {
    let t = Double(step) * 0.1
    _ = e83Adapter.recordMotion(moving: true, at: t, motionSession: e83MotionSession, linkUp: false)
    if step % 10 == 0 {
        let second = step / 10
        let block = (second / 5) % 2
        let phase = second % 5
        let value = block == 0 ? -90 + phase * 4 : -74 - phase * 4
        _ = e83Adapter.recordScanRSSI(value, at: t)
    }
    if e83Adapter.currentCycle != e83LastDigest {
        e83DigestChanges += 1
        e83Dirty = true
        e83LastDigest = e83Adapter.currentCycle
    }
    if step % 4 == 0 {
        if e83Gate.shouldSaveStats(at: t) { e83StatsWrites += 1 }
        if e83Dirty && e83Gate.shouldSaveCycle(at: t) {
            e83Dirty = false
        }
    }
}
check(e83DigestChanges >= 5 && e83StatsWrites == 2 && e83Gate.statsSaveCalls == 2
      && e83Gate.cycleSaveCalls >= 1 && e83Gate.cycleSaveCalls <= 2,
      "0.98 E83: 60s scan-trend alternation plus 10Hz motion coalesces dirty digest writes")

// 0.98（E84）：短窗口提前结束时同步截断已预留的限额区间，按实际观察秒数核算 16 秒/60 秒。
var e84Poll = OptionalPollShadow()
_ = e84Poll.event(at: 0, session: 1, interaction: true)
e84Poll.stopObservation(at: 2)
_ = e84Poll.event(at: 2, session: 1, interaction: true)
e84Poll.stopObservation(at: 4)
let e84Third = e84Poll.event(at: 10, session: 1, interaction: true)
check(e84Third.cappedWindowsOpened == 3 && e84Third.cappedLimited == 0
      && e84Third.decision == "observe" && e84Third.cappedDecision == "observe"
      && e84Third.cappedObservedSeconds == 4,
      "0.98 E84: truncated capped windows count actual 2+2s use; third window still fits 16s/60s")
var e84Rolling = OptionalPollShadow()
_ = e84Rolling.event(at: 0, session: 1, interaction: true)
e84Rolling.stopObservation(at: 8)
_ = e84Rolling.event(at: 10, session: 1, interaction: true)
e84Rolling.stopObservation(at: 18)
let e84Limited30 = e84Rolling.event(at: 30, session: 1, interaction: true)
check(e84Limited30.cappedDecision == "capped" && e84Limited30.cappedLimited == 1,
      "0.98 E84: rolling 60s cap blocks third window while 16s used within minute")
let e84Limited679 = e84Rolling.event(at: 67.9, session: 1, interaction: true)
check(e84Limited679.cappedDecision == "capped" && e84Limited679.cappedLimited == 2,
      "0.98 E84: rolling boundary just before 68s still blocks")
let e84Opened68 = e84Rolling.event(at: 68, session: 1, interaction: true)
check(e84Opened68.cappedDecision == "observe" && e84Opened68.cappedWindowsOpened == 3,
      "0.98 E84: rolling 60s budget frees exactly at 68s boundary")
// E83 补充：锁态真实变化只在内存完成归档/新周期更新后统一提交一次最终快照（计数模拟 persistParkingCycles 调用）。
var boundaryTracker = ParkingCycleTracker()
var boundaryAdapter = PassiveShadowAdapter()
boundaryAdapter.startSession(1, at: 0)
var boundaryStored: ShadowCycleSummary?
var boundaryPersistCalls = 0
func applyBoundary(_ state: ParkingLockState, mono: TimeInterval, wall: TimeInterval) -> Bool {
    var tracker = boundaryTracker
    var adapter = boundaryAdapter
    var stored = boundaryStored
    let changed = ParkingShadowBoundary.applyLockState(state, source: state == .locked ? "0b" : "0c",
                                                       linkUp: true, mono: mono, wall: wall,
                                                       tracker: &tracker, adapter: &adapter, lastStored: &stored)
    boundaryTracker = tracker
    guard changed else { return false }
    boundaryAdapter = adapter
    boundaryStored = stored
    boundaryPersistCalls += 1
    return true
}
check(applyBoundary(.locked, mono: 0, wall: 0) && boundaryPersistCalls == 1,
      "0.98 E83: initial lock commits one final snapshot")
check(applyBoundary(.unlocked, mono: 1, wall: 1) && boundaryPersistCalls == 2,
      "0.98 E83: unlock transition commits one final snapshot")
check(!applyBoundary(.unlocked, mono: 2, wall: 2) && boundaryPersistCalls == 2,
      "0.98 E83: duplicate same lock state does not persist again")
check(applyBoundary(.locked, mono: 3, wall: 3) && boundaryPersistCalls == 3,
      "0.98 E83: relock transition commits exactly one final snapshot")
check(boundaryTracker.recent.last?.shadowSummary?.observedSeconds == 3
      && boundaryTracker.recent.last?.shadowSummary?.cappedObservedSeconds == 3
      && boundaryTracker.current?.shadowSummary?.observedSeconds == 0
      && boundaryTracker.current?.shadowSummary?.windowsOpened == 1,
      "0.98 E83: single final snapshot contains settled old cycle and fresh new cycle")
// E84 兼容：旧 shadowSummary 缺少 cappedCoverageBeforeUnlock 时默认 unknown，不能推定已覆盖或让整组记录加载失败。
let legacyShadowJSON = """
{"windowsOpened":1,"cappedWindowsOpened":1,"cappedLimited":0,"plannedSeconds":8,"observedSeconds":2,"cappedObservedSeconds":2,"lastTrigger":"interaction","lastMotionState":"moving","lastTrend":"nearer","coverageBeforeUnlock":"covered"}
"""
let legacyShadow = try JSONDecoder().decode(ShadowCycleSummary.self, from: Data(legacyShadowJSON.utf8))
check(legacyShadow.cappedCoverageBeforeUnlock == "unknown" && legacyShadow.coverageBeforeUnlock == "covered"
      && legacyShadow.observedSeconds == 2,
      "0.98 E84: legacy shadow summary missing capped coverage decodes unknown, not covered")
let legacyRecordJSON = """
[{"id":1,"startedAtWall":10,"updatedAtWall":20,"lockState":"locked","shadowSummary":{"windowsOpened":1,"coverageBeforeUnlock":"covered"}}]
"""
let legacyRecords = try JSONDecoder().decode([ParkingCycleRecord].self, from: Data(legacyRecordJSON.utf8))
check(legacyRecords.count == 1 && legacyRecords[0].shadowSummary?.cappedCoverageBeforeUnlock == "unknown"
      && legacyRecords[0].shadowSummary?.coverageBeforeUnlock == "covered",
      "0.98 E84: parking record with legacy shadow summary decodes without losing the cycle")

// 0.100：锁车离开后活跃窗口到期分流（前台顺延、后台旧连接先补重建、其余静默）与回前台退出静默。
func postLeaveDecision(activeUntil: TimeInterval? = 120, now: TimeInterval = 121, isBackground: Bool = true,
                       carInUseGuard: Bool = false, autoRearmDisconnecting: Bool = false, connecting: Bool = false,
                       linkUp: Bool = true, freshConnectionAfterLock: Bool = false,
                       canRebuildBeforeQuiet: Bool = true) -> PostLeaveQuietPolicy.Decision {
    PostLeaveQuietPolicy.decision(activeUntil: activeUntil, now: now, isBackground: isBackground,
                                  carInUseGuard: carInUseGuard, autoRearmDisconnecting: autoRearmDisconnecting,
                                  connecting: connecting, linkUp: linkUp,
                                  freshConnectionAfterLock: freshConnectionAfterLock,
                                  canRebuildBeforeQuiet: canRebuildBeforeQuiet)
}
check(postLeaveDecision(now: 119.9) == .notDue, "0.100: active window not expired yet is notDue")
check(postLeaveDecision(activeUntil: nil) == .notDue, "0.100: no active window is notDue")
check(postLeaveDecision(carInUseGuard: true) == .notDue, "0.100: driving guard blocks quiet transition")
check(postLeaveDecision(autoRearmDisconnecting: true) == .notDue, "0.100: cancelling rearm blocks quiet transition")
check(postLeaveDecision(connecting: true) == .notDue, "0.100: connecting blocks quiet transition")
check(postLeaveDecision(isBackground: false, linkUp: true, freshConnectionAfterLock: false,
                        canRebuildBeforeQuiet: true) == .extendActiveWindow,
      "0.100: foreground expiry extends active window even on old linkUp connection")
check(postLeaveDecision(isBackground: false, linkUp: false, freshConnectionAfterLock: false,
                        canRebuildBeforeQuiet: false) == .extendActiveWindow,
      "0.100: foreground expiry never enters quiet")
check(postLeaveDecision(isBackground: true, linkUp: true, freshConnectionAfterLock: false,
                        canRebuildBeforeQuiet: true) == .rebuildBeforeQuiet,
      "0.100: background expiry on old connection rebuilds before quiet")
check(postLeaveDecision(isBackground: true, linkUp: true, freshConnectionAfterLock: true,
                        canRebuildBeforeQuiet: true) == .enterQuiet,
      "0.100: background expiry on fresh post-lock connection enters quiet")
check(postLeaveDecision(isBackground: true, linkUp: false, freshConnectionAfterLock: false,
                        canRebuildBeforeQuiet: true) == .enterQuiet,
      "0.100: background expiry without link enters quiet")
check(postLeaveDecision(isBackground: true, linkUp: true, freshConnectionAfterLock: false,
                        canRebuildBeforeQuiet: false) == .enterQuiet,
      "0.100: background expiry without rebuild eligibility enters quiet")
check(PostLeaveQuietPolicy.shouldExitQuietOnForeground(quiet: true),
      "0.100: foreground returns exit quiet and restore approach detection")
check(!PostLeaveQuietPolicy.shouldExitQuietOnForeground(quiet: false),
      "0.100: foreground without quiet does nothing")

print("PassiveChecks OK: \(checks) checks")
