import Foundation
#if canImport(Glibc)
import Glibc
#endif
#if canImport(Darwin)
import Darwin
#endif

// E05 时间线回归：目标广播每 0.5 秒一次直到第 10 秒，之后静默；过期计时器按「距最后观察」重新计算等待。
var checks = 0
func check(_ ok: Bool, _ message: String) {
    checks += 1
    if !ok {
        print("FRESHNESS CHECK FAILED: \(message)")
        exit(1)
    }
}

check(ScanPolicy.freshnessWindow == 15, "window is 15s")
check(ScanPolicy.freshnessWait(age: 0) == 15, "wait at age 0")
check(ScanPolicy.freshnessWait(age: 5.5) == 9.5, "wait at age 5.5")
check(ScanPolicy.freshnessWait(age: 15) == 0, "wait at age 15")
check(ScanPolicy.freshnessWait(age: 20) == 0, "wait after stale is 0")

// 1) 0..9.5 每 0.5s 一次广播，之后静默；首轮计时器在 t=15 醒来时只静默了 5.5s，应续排到 t=24.5 才过期。
var lastSeen = 0.0
var t = 0.5
while t <= 9.5 {
    lastSeen = t
    t += 0.5
}
var wake = 15.0
var expiredAt: Double?
for _ in 0..<10 {
    let wait = ScanPolicy.freshnessWait(age: wake - lastSeen)
    if wait <= 0 {
        expiredAt = wake
        break
    }
    wake += wait
}
check(expiredAt != nil && abs(expiredAt! - 24.5) < 0.0001, "expires at 24.5s (last seen 9.5 + 15), got \(String(describing: expiredAt))")
check(ScanPolicy.fresh(30 - lastSeen) == false, "at t=30 not fresh")

// 2) 只在 t=0 看到一次：计时器 t=15 醒来即过期，不能保留打勾到 t=30。
let singleWait = ScanPolicy.freshnessWait(age: 15 - 0)
check(singleWait == 0, "single sighting expires at 15s")

// 3) 断流后 t=20 又出现：从新的 lastSeen 起重新获得 15 秒，旧计时器（旧 generation）不能撤销它。
lastSeen = 20
check(abs(ScanPolicy.freshnessWait(age: 24.9 - lastSeen) - 10.1) < 0.0001, "refresh restarts window from new lastSeen")
check(ScanPolicy.fresh(24.9 - lastSeen) == true && ScanPolicy.fresh(35 - lastSeen) == false, "freshness window bounds")

print("Freshness checks passed: \(checks)")
