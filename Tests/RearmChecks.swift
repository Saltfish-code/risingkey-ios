import Foundation
#if canImport(Glibc)
import Glibc
#endif
#if canImport(Darwin)
import Darwin
#endif

// 0.82 无感循环判定回归：合成 RSSI 序列，不连接硬件。
var checks = 0
func check(_ ok: Bool, _ message: String) {
    checks += 1
    if !ok {
        print("REARM CHECK FAILED: \(message)")
        exit(1)
    }
}

// 1. 持续近处不触发任何事件。
var p = RearmPolicy()
var events: [RearmPolicy.Event] = []
for i in 0..<8 {
    if let e = p.observe(rssi: -55, at: Double(i) * 0.5) { events.append(e) }
}
check(events.isEmpty, "steady near produces no event")

// 2. 短暂走远不足 farHold 不触发；回到近处也不触发。
for i in 0..<10 {
    if let e = p.observe(rssi: -85, at: 4.0 + Double(i) * 0.5) { events.append(e) }
}
for i in 0..<4 {
    if let e = p.observe(rssi: -60, at: 10.0 + Double(i) * 0.5) { events.append(e) }
}
check(events.isEmpty, "short far blip does not arm")

// 3. 持续远处 6 秒只触发一次 away；继续远处不重复触发。
p = RearmPolicy()
events = []
var awayAt: TimeInterval?
for i in 0...16 {
    let t = Double(i) * 0.5 // 0.0 ... 8.0
    if let e = p.observe(rssi: -85, at: t) {
        events.append(e)
        if e == .away, awayAt == nil { awayAt = t }
    }
}
check(events == [.away], "sustained far emits exactly one away")
check(awayAt != nil && awayAt! >= 6.0 && awayAt! <= 8.0, "away after median window plus farHold")
if let e = p.observe(rssi: -88, at: 8.5) { events.append(e) }
check(events == [.away], "extra far sample does not duplicate away")

// 4. 走远后持续近处约 1.5 秒触发一次 approach；随后近处不再触发。
events = []
var approachAt: TimeInterval?
for i in 0...8 {
    let t = 9.0 + Double(i) * 0.5 // 9.0 ... 13.0
    if let e = p.observe(rssi: -60, at: t) {
        events.append(e)
        if e == .approach, approachAt == nil { approachAt = t }
    }
}
check(events == [.approach], "sustained near after away emits one approach")
check(approachAt != nil && approachAt! >= 10.5 && approachAt! <= 13.0, "approach after median window plus nearHold")
for i in 0..<6 {
    if let e = p.observe(rssi: -60, at: 14.0 + Double(i) * 0.5) { events.append(e) }
}
check(events == [.approach], "near after approach does not retrigger")

// 5. 走远后单次近处尖峰不触发 approach（需连续中位数）。
p = RearmPolicy()
for i in 0...16 {
    _ = p.observe(rssi: -85, at: Double(i) * 0.5)
}
check(p.away, "armed away")
var spikeEvents: [RearmPolicy.Event] = []
if let e = p.observe(rssi: -60, at: 9.0) { spikeEvents.append(e) }
if let e = p.observe(rssi: -60, at: 9.5) { spikeEvents.append(e) }
if let e = p.observe(rssi: -85, at: 10.0) { spikeEvents.append(e) }
if let e = p.observe(rssi: -85, at: 10.5) { spikeEvents.append(e) }
check(spikeEvents.isEmpty && p.away, "short near spike does not approach")
for i in 0...5 {
    if let e = p.observe(rssi: -60, at: 11.0 + Double(i) * 0.5) { spikeEvents.append(e) }
}
check(spikeEvents == [.approach], "sustained near after spike approaches once")

// 6. forceAway 只触发一次，之后近处仍可 approach。
p = RearmPolicy()
for i in 0..<5 {
    _ = p.observe(rssi: -50, at: Double(i) * 0.5)
}
check(p.forceAway() == .away, "forceAway emits away")
check(p.forceAway() == nil, "forceAway does not duplicate")
var forcedEvents: [RearmPolicy.Event] = []
for i in 0...5 {
    if let e = p.observe(rssi: -62, at: 3.0 + Double(i) * 0.5) { forcedEvents.append(e) }
}
check(forcedEvents == [.approach], "approach after forceAway")

// 7. 超过 gapReset 无样本会清掉未完成的走远/走近计时。
p = RearmPolicy()
for i in 0...8 {
    _ = p.observe(rssi: -85, at: Double(i) * 0.5) // 到 4.0 秒仍不足 6 秒
}
check(!p.away, "not away before farHold")
_ = p.observe(rssi: -85, at: 9.0) // 间隔 5 秒 > gapReset，重新计时
for i in 1...15 {
    _ = p.observe(rssi: -85, at: 9.0 + Double(i) * 0.5)
}
check(p.away, "away after fresh sustained far following gap")
// reset 清空状态
p.reset()
check(!p.away, "reset clears away")

// 8. 0.89 行车保护：farHoldOverride 延长走远确认；未满 20 秒不判走远，满了才 away。
p = RearmPolicy(farThreshold: -80, nearThreshold: -70, gapReset: 6.0)
var guardedEvents: [RearmPolicy.Event] = []
var guardedAwayAt: TimeInterval?
for i in 0...52 {
    let t = Double(i) * 0.5 // 0 ... 26s
    if let e = p.observe(rssi: -85, at: t, farHoldOverride: 20.0) {
        guardedEvents.append(e)
        if e == .away, guardedAwayAt == nil { guardedAwayAt = t }
    }
}
check(guardedEvents == [.away], "guarded far emits exactly one away")
check(guardedAwayAt != nil && guardedAwayAt! >= 21.0 && guardedAwayAt! <= 22.0, "guarded farHold delays away until 20s sustained far")

// 9. 0.98（E57）：样本空窗（> gapReset）后方向未知并清除过期样本；单个/连续强样本在重新形成走远证据前不得合成 approach。
p = RearmPolicy()
for i in 0...16 {
    _ = p.observe(rssi: -85, at: Double(i) * 0.5)
}
check(p.away, "E57: away before gap")
let gapEvent = p.observe(rssi: -60, at: 30.0)
check(gapEvent == nil && !p.away, "E57: sample gap resets away to unknown")
var gapEvents: [RearmPolicy.Event] = []
for i in 1...8 {
    if let e = p.observe(rssi: -60, at: 30.0 + Double(i) * 0.5) { gapEvents.append(e) }
}
check(gapEvents.isEmpty, "E57: strong samples after gap cannot synthesize approach")

// 10. 0.98（E61）：S22 挂起空窗后强样本不合成“离开再返回”；S25 中间带不累计走远，短时掉到 -78 后回 -82 不触发。
p = RearmPolicy()
var s22Events: [RearmPolicy.Event] = []
for (t, r) in [(0.0, -60.0), (16.0, -60.0), (18.0, -60.0), (20.0, -60.0), (22.0, -60.0)] {
    if let e = p.observe(rssi: Int(r), at: t) { s22Events.append(e) }
}
check(s22Events.isEmpty && !p.away, "E61 S22: suspend gap strong samples do not synthesize away/approach")
p = RearmPolicy()
var s25Events: [RearmPolicy.Event] = []
let s25: [Int] = [-82, -82, -82, -78, -78, -78, -78, -82, -82]
for (i, r) in s25.enumerated() {
    if let e = p.observe(rssi: r, at: Double(i)) { s25Events.append(e) }
}
check(s25Events.isEmpty && !p.away, "E61 S25: middle-band samples do not accumulate sustained away")

// 11. 0.98：解锁后未开门超时回锁（33s、无 0d、无 0b、非 guard）应触发近处重建。
check(TimeoutRelockPolicy.shouldRearmNear(unlockedAt: 100.0, now: 133.0, sawCarInUse: false, lastLockNotifyAt: nil, carInUseGuard: false), "timeout relock near: 33s no carInUse no 0b")
check(!TimeoutRelockPolicy.shouldRearmNear(unlockedAt: 100.0, now: 133.0, sawCarInUse: true, lastLockNotifyAt: nil, carInUseGuard: false), "timeout relock near: sawCarInUse blocks")
check(!TimeoutRelockPolicy.shouldRearmNear(unlockedAt: 100.0, now: 133.0, sawCarInUse: false, lastLockNotifyAt: nil, carInUseGuard: true), "timeout relock near: carInUseGuard blocks")
check(!TimeoutRelockPolicy.shouldRearmNear(unlockedAt: nil, now: 133.0, sawCarInUse: false, lastLockNotifyAt: nil, carInUseGuard: false), "timeout relock near: nil unlockedAt blocks")
check(!TimeoutRelockPolicy.shouldRearmNear(unlockedAt: 100.0, now: 110.0, sawCarInUse: false, lastLockNotifyAt: nil, carInUseGuard: false), "timeout relock near: age 10 too early")
check(!TimeoutRelockPolicy.shouldRearmNear(unlockedAt: 100.0, now: 170.0, sawCarInUse: false, lastLockNotifyAt: nil, carInUseGuard: false), "timeout relock near: age 70 too late")
check(!TimeoutRelockPolicy.shouldRearmNear(unlockedAt: 100.0, now: 133.0, sawCarInUse: false, lastLockNotifyAt: 130.0, carInUseGuard: false), "timeout relock near: 0b notify 3s ago blocks")
check(TimeoutRelockPolicy.shouldRearmNear(unlockedAt: 100.0, now: 133.0, sawCarInUse: false, lastLockNotifyAt: 121.0, carInUseGuard: false), "timeout relock near: 0b notify 12s ago allows")

// 12. 0.98：超时回锁后恢复必须“离开证据 -> 再接近证据”；静止近场不触发。
var g = TimeoutRelockRecoveryPolicy()
g.arm()
var timeoutRelockTriggers = 0
for i in 0..<360 {
    if g.observe(rssi: -63, at: Double(i) * 0.5) { timeoutRelockTriggers += 1 }
}
check(timeoutRelockTriggers == 0, "timeout relock recovery: stationary near 3min never triggers")
check(g.isArmed, "timeout relock recovery: stationary near keeps armed")

// 12b. 近场小幅波动也不触发（没有离开证据）。
g = TimeoutRelockRecoveryPolicy()
g.arm()
var wobbleTriggers = 0
let wobble = [-70, -58, -66, -72, -60, -68, -62, -74, -59, -67]
for i in 0..<180 {
    if g.observe(rssi: wobble[i % wobble.count], at: Double(i) * 0.5) { wobbleTriggers += 1 }
}
check(wobbleTriggers == 0, "timeout relock recovery: near wobble never triggers")
check(g.isArmed, "timeout relock recovery: near wobble keeps armed")

// 12c. 真实折返可恢复：先离开（<= -80 持续 >=3s）再接近（>= -70 持续 >=1.5s）只触发一次。
g = TimeoutRelockRecoveryPolicy()
g.arm()
var returnTriggers = 0
for i in 0..<4 { // 0.0...1.5s 近场，不触发
    if g.observe(rssi: -63, at: Double(i) * 0.5) { returnTriggers += 1 }
}
check(returnTriggers == 0, "timeout relock recovery: near before leave does not trigger")
for i in 0..<10 { // 2.0...6.5s 持续远离，形成离开证据
    if g.observe(rssi: -84, at: 2.0 + Double(i) * 0.5) { returnTriggers += 1 }
}
check(returnTriggers == 0, "timeout relock recovery: leaving does not trigger by itself")
for i in 0..<6 { // 7.0...9.5s 再接近，应触发一次
    if g.observe(rssi: -66, at: 7.0 + Double(i) * 0.5) { returnTriggers += 1 }
}
check(returnTriggers == 1, "timeout relock recovery: leave then near triggers once")
check(!g.isArmed, "timeout relock recovery: disarmed after trigger")
for i in 0..<20 { // 继续近场，不再触发
    if g.observe(rssi: -60, at: 10.0 + Double(i) * 0.5) { returnTriggers += 1 }
}
check(returnTriggers == 1, "timeout relock recovery: no retrigger after success")

// 12d. 短暂掉落不足 farHold 后回到近场：不构成离开证据。
g = TimeoutRelockRecoveryPolicy()
g.arm()
var shortDropTriggers = 0
for i in 0..<4 { if g.observe(rssi: -82, at: Double(i) * 0.5) { shortDropTriggers += 1 } } // 仅 2s，不足 3s
for i in 0..<12 { if g.observe(rssi: -65, at: 2.0 + Double(i) * 0.5) { shortDropTriggers += 1 } }
check(shortDropTriggers == 0, "timeout relock recovery: short drop without farHold does not trigger")
check(g.isArmed, "timeout relock recovery: short drop keeps armed")

// 12e. 锁通知晚到：cancel 后不再触发；重新 arm 需要重新积累证据。
g = TimeoutRelockRecoveryPolicy()
g.arm()
var lateLockTriggers = 0
for i in 0..<4 { if g.observe(rssi: -64, at: Double(i) * 0.5) { lateLockTriggers += 1 } }
g.cancel()
for i in 0..<10 { if g.observe(rssi: -84, at: 2.0 + Double(i) * 0.5) { lateLockTriggers += 1 } }
for i in 0..<8 { if g.observe(rssi: -66, at: 7.0 + Double(i) * 0.5) { lateLockTriggers += 1 } }
check(lateLockTriggers == 0, "timeout relock recovery: late lock cancel prevents trigger")
check(!g.isArmed, "timeout relock recovery: cancel clears armed")
g.arm()
var rearmTriggers = 0
for i in 0..<6 { if g.observe(rssi: -66, at: 20.0 + Double(i) * 0.5) { rearmTriggers += 1 } } // 只有接近，没有离开
check(rearmTriggers == 0, "timeout relock recovery: re-arm needs fresh leave evidence")
for i in 0..<10 { if g.observe(rssi: -84, at: 23.0 + Double(i) * 0.5) { rearmTriggers += 1 } }
for i in 0..<6 { if g.observe(rssi: -66, at: 28.0 + Double(i) * 0.5) { rearmTriggers += 1 } }
check(rearmTriggers == 1, "timeout relock recovery: re-arm works after fresh leave then near")

// 12f. 样本空窗（gap > 6s）不把空窗当离开证据。
g = TimeoutRelockRecoveryPolicy()
g.arm()
var gapTriggers = 0
for i in 0..<4 { if g.observe(rssi: -64, at: Double(i) * 0.5) { gapTriggers += 1 } }
for i in 0..<4 { if g.observe(rssi: -65, at: 12.0 + Double(i) * 0.5) { gapTriggers += 1 } } // gap 10s 后直接近场
check(gapTriggers == 0, "timeout relock recovery: gap does not synthesize leave evidence")
for i in 0..<10 { if g.observe(rssi: -84, at: 14.0 + Double(i) * 0.5) { gapTriggers += 1 } }
for i in 0..<6 { if g.observe(rssi: -66, at: 19.0 + Double(i) * 0.5) { gapTriggers += 1 } }
check(gapTriggers == 1, "timeout relock recovery: real leave then near after gap triggers once")

print("RearmChecks OK: \(checks) checks")
